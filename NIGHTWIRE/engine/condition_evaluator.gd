class_name ConditionEvaluator
extends RefCounted
## Safe recursive-descent parser and evaluator for episode condition expressions.
## Supports: flag("id"), has_evidence("id"), trust("char_id"), choice("id"),
## puzzle_solved("id"), objective_done("id"), var("name"), literals, comparisons
## (==, !=, >=, <=, >, <), AND / OR / NOT, and parentheses. Zero eval/code execution.

enum TokenType {
	IDENT,
	STRING,
	NUMBER,
	BOOL,
	AND,
	OR,
	NOT,
	LPAREN,
	RPAREN,
	OP,
	EOF,
}

const VALID_FUNCTIONS: Array[String] = [
	"flag",
	"has_evidence",
	"trust",
	"choice",
	"puzzle_solved",
	"objective_done",
	"var",
]


static func validate_expression(expr: String) -> Dictionary:
	var trimmed := expr.strip_edges()
	if trimmed.is_empty():
		return {"ok": true}
	var tok_res := _tokenize(trimmed)
	if not tok_res.get("ok", false):
		return tok_res
	var parser := _Parser.new(tok_res["tokens"])
	var parse_res := parser.parse()
	if not parse_res.get("ok", false):
		return parse_res
	return {"ok": true}


static func evaluate(expr: String, state: Dictionary) -> Dictionary:
	var trimmed := expr.strip_edges()
	if trimmed.is_empty():
		return {"ok": true, "value": true}
	var tok_res := _tokenize(trimmed)
	if not tok_res.get("ok", false):
		return {"ok": false, "value": false, "error": tok_res["error"]}
	var parser := _Parser.new(tok_res["tokens"])
	var parse_res := parser.parse()
	if not parse_res.get("ok", false):
		return {"ok": false, "value": false, "error": parse_res["error"]}
	var eval_res := _eval_ast(parse_res["ast"], state)
	if not eval_res.get("ok", false):
		return {"ok": false, "value": false, "error": eval_res["error"]}
	return {"ok": true, "value": bool(eval_res["value"])}


static func _tokenize(src: String) -> Dictionary:
	var tokens: Array[Dictionary] = []
	var i := 0
	var n := src.length()
	while i < n:
		var ch := src[i]
		if ch == " " or ch == "\t" or ch == "\n" or ch == "\r":
			i += 1
			continue
		if ch == "(":
			tokens.append({"type": TokenType.LPAREN, "value": "("})
			i += 1
			continue
		if ch == ")":
			tokens.append({"type": TokenType.RPAREN, "value": ")"})
			i += 1
			continue
		if ch == "\"" or ch == "'":
			var quote := ch
			i += 1
			var buf := ""
			var closed := false
			while i < n:
				var c := src[i]
				if c == "\\" and i + 1 < n:
					buf += src[i + 1]
					i += 2
					continue
				if c == quote:
					closed = true
					i += 1
					break
				buf += c
				i += 1
			if not closed:
				return {"ok": false, "error": "Unterminated string literal in condition"}
			tokens.append({"type": TokenType.STRING, "value": buf})
			continue
		if ch == "!" and i + 1 < n and src[i + 1] == "=":
			tokens.append({"type": TokenType.OP, "value": "!="})
			i += 2
			continue
		if ch == "=" and i + 1 < n and src[i + 1] == "=":
			tokens.append({"type": TokenType.OP, "value": "=="})
			i += 2
			continue
		if ch == ">" and i + 1 < n and src[i + 1] == "=":
			tokens.append({"type": TokenType.OP, "value": ">="})
			i += 2
			continue
		if ch == "<" and i + 1 < n and src[i + 1] == "=":
			tokens.append({"type": TokenType.OP, "value": "<="})
			i += 2
			continue
		if ch == ">" or ch == "<":
			tokens.append({"type": TokenType.OP, "value": ch})
			i += 1
			continue
		if ch == "&" and i + 1 < n and src[i + 1] == "&":
			tokens.append({"type": TokenType.AND, "value": "AND"})
			i += 2
			continue
		if ch == "|" and i + 1 < n and src[i + 1] == "|":
			tokens.append({"type": TokenType.OR, "value": "OR"})
			i += 2
			continue
		if ch == "!":
			tokens.append({"type": TokenType.NOT, "value": "NOT"})
			i += 1
			continue
		if _is_digit(ch) or (ch == "-" and i + 1 < n and _is_digit(src[i + 1])):
			var start := i
			if ch == "-":
				i += 1
			var has_dot := false
			while i < n:
				var c := src[i]
				if _is_digit(c):
					i += 1
				elif c == "." and not has_dot:
					has_dot = true
					i += 1
				else:
					break
			var num_str := src.substr(start, i - start)
			var num_val: Variant = num_str.to_float() if has_dot else num_str.to_int()
			tokens.append({"type": TokenType.NUMBER, "value": num_val})
			continue
		if _is_ident_start(ch):
			var start := i
			while i < n and _is_ident_char(src[i]):
				i += 1
			var word := src.substr(start, i - start)
			var upper := word.to_upper()
			if upper == "AND":
				tokens.append({"type": TokenType.AND, "value": "AND"})
			elif upper == "OR":
				tokens.append({"type": TokenType.OR, "value": "OR"})
			elif upper == "NOT":
				tokens.append({"type": TokenType.NOT, "value": "NOT"})
			elif word.to_lower() == "true":
				tokens.append({"type": TokenType.BOOL, "value": true})
			elif word.to_lower() == "false":
				tokens.append({"type": TokenType.BOOL, "value": false})
			else:
				tokens.append({"type": TokenType.IDENT, "value": word})
			continue
		return {"ok": false, "error": "Unexpected character '%s' in condition '%s'" % [ch, src]}

	tokens.append({"type": TokenType.EOF, "value": ""})
	return {"ok": true, "tokens": tokens}


static func _is_digit(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return c >= 48 and c <= 57


static func _is_ident_start(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 95


static func _is_ident_char(ch: String) -> bool:
	return _is_ident_start(ch) or _is_digit(ch)


static func _eval_ast(node: Dictionary, state: Dictionary) -> Dictionary:
	var kind: String = node.get("kind", "")
	match kind:
		"literal":
			return {"ok": true, "value": node["value"]}
		"not":
			var sub := _eval_ast(node["operand"], state)
			if not sub["ok"]:
				return sub
			return {"ok": true, "value": not bool(sub["value"])}
		"and":
			var left := _eval_ast(node["left"], state)
			if not left["ok"]:
				return left
			if not bool(left["value"]):
				return {"ok": true, "value": false}
			var right := _eval_ast(node["right"], state)
			if not right["ok"]:
				return right
			return {"ok": true, "value": bool(right["value"])}
		"or":
			var left := _eval_ast(node["left"], state)
			if not left["ok"]:
				return left
			if bool(left["value"]):
				return {"ok": true, "value": true}
			var right := _eval_ast(node["right"], state)
			if not right["ok"]:
				return right
			return {"ok": true, "value": bool(right["value"])}
		"cmp":
			var lv := _eval_ast(node["left"], state)
			if not lv["ok"]:
				return lv
			var rv := _eval_ast(node["right"], state)
			if not rv["ok"]:
				return rv
			return _compare_values(lv["value"], rv["value"], node["op"])
		"call":
			var fn_name: String = node["fn"]
			var arg: String = node["arg"]
			match fn_name:
				"flag":
					var flags: Dictionary = state.get("flags", {})
					return {"ok": true, "value": bool(flags.get(arg, false))}
				"has_evidence":
					var evidence: Array = state.get("evidence", [])
					return {"ok": true, "value": evidence.has(arg)}
				"trust":
					var trusts: Dictionary = state.get("trust", {})
					return {"ok": true, "value": float(trusts.get(arg, 0))}
				"choice":
					var choices: Array = state.get("choice_history", [])
					for entry in choices:
						if typeof(entry) == TYPE_STRING and entry == arg:
							return {"ok": true, "value": true}
						if typeof(entry) == TYPE_DICTIONARY and str(entry.get("choice_id", "")) == arg:
							return {"ok": true, "value": true}
					return {"ok": true, "value": false}
				"puzzle_solved":
					var puzzles: Dictionary = state.get("puzzles", {})
					var p_state: Variant = puzzles.get(arg, {})
					if typeof(p_state) == TYPE_DICTIONARY:
						return {"ok": true, "value": bool(p_state.get("solved", false))}
					return {"ok": true, "value": bool(p_state)}
				"objective_done":
					var objectives: Array = state.get("objectives_done", [])
					return {"ok": true, "value": objectives.has(arg)}
				"var":
					var vars_dict: Dictionary = state.get("variables", {})
					return {"ok": true, "value": vars_dict.get(arg, null)}
				_:
					return {"ok": false, "value": false, "error": "Unsupported function '%s'" % fn_name}
		_:
			return {"ok": false, "value": false, "error": "Unknown AST node '%s'" % kind}


static func _compare_values(a: Variant, b: Variant, op: String) -> Dictionary:
	var a_num := typeof(a) == TYPE_INT or typeof(a) == TYPE_FLOAT
	var b_num := typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT
	if op in [">", "<", ">=", "<="]:
		if not (a_num and b_num):
			return {"ok": false, "value": false, "error": "Numeric comparison '%s' requires numeric operands" % op}
		var fa := float(a)
		var fb := float(b)
		match op:
			">":
				return {"ok": true, "value": fa > fb}
			"<":
				return {"ok": true, "value": fa < fb}
			">=":
				return {"ok": true, "value": fa >= fb}
			"<=":
				return {"ok": true, "value": fa <= fb}
	if op == "==":
		if a_num and b_num:
			return {"ok": true, "value": is_equal_approx(float(a), float(b))}
		return {"ok": true, "value": a == b}
	if op == "!=":
		if a_num and b_num:
			return {"ok": true, "value": not is_equal_approx(float(a), float(b))}
		return {"ok": true, "value": a != b}
	return {"ok": false, "value": false, "error": "Unsupported operator '%s'" % op}


class _Parser extends RefCounted:
	var _tokens: Array[Dictionary]
	var _pos: int = 0

	func _init(tokens: Array[Dictionary]) -> void:
		_tokens = tokens

	func parse() -> Dictionary:
		var res := _parse_or()
		if not res["ok"]:
			return res
		if _peek()["type"] != TokenType.EOF:
			return {"ok": false, "error": "Unexpected trailing token '%s'" % str(_peek()["value"])}
		return res

	func _peek() -> Dictionary:
		return _tokens[_pos]

	func _advance() -> Dictionary:
		var t := _tokens[_pos]
		if _pos < _tokens.size() - 1:
			_pos += 1
		return t

	func _parse_or() -> Dictionary:
		var left := _parse_and()
		if not left["ok"]:
			return left
		while _peek()["type"] == TokenType.OR:
			_advance()
			var right := _parse_and()
			if not right["ok"]:
				return right
			left = {"ok": true, "ast": {"kind": "or", "left": left["ast"], "right": right["ast"]}}
		return left

	func _parse_and() -> Dictionary:
		var left := _parse_not()
		if not left["ok"]:
			return left
		while _peek()["type"] == TokenType.AND:
			_advance()
			var right := _parse_not()
			if not right["ok"]:
				return right
			left = {"ok": true, "ast": {"kind": "and", "left": left["ast"], "right": right["ast"]}}
		return left

	func _parse_not() -> Dictionary:
		if _peek()["type"] == TokenType.NOT:
			_advance()
			var sub := _parse_not()
			if not sub["ok"]:
				return sub
			return {"ok": true, "ast": {"kind": "not", "operand": sub["ast"]}}
		return _parse_comparison()

	func _parse_comparison() -> Dictionary:
		var left := _parse_primary()
		if not left["ok"]:
			return left
		if _peek()["type"] == TokenType.OP:
			var op: String = _advance()["value"]
			var right := _parse_primary()
			if not right["ok"]:
				return right
			return {"ok": true, "ast": {"kind": "cmp", "op": op, "left": left["ast"], "right": right["ast"]}}
		return left

	func _parse_primary() -> Dictionary:
		var tok := _peek()
		match tok["type"]:
			TokenType.LPAREN:
				_advance()
				var inner := _parse_or()
				if not inner["ok"]:
					return inner
				if _peek()["type"] != TokenType.RPAREN:
					return {"ok": false, "error": "Expected ')' in condition"}
				_advance()
				return inner
			TokenType.BOOL, TokenType.NUMBER, TokenType.STRING:
				_advance()
				return {"ok": true, "ast": {"kind": "literal", "value": tok["value"]}}
			TokenType.IDENT:
				var fn_name: String = _advance()["value"]
				if not VALID_FUNCTIONS.has(fn_name):
					return {"ok": false, "error": "Unknown condition predicate '%s'" % fn_name}
				if _peek()["type"] != TokenType.LPAREN:
					return {"ok": false, "error": "Expected '(' after predicate '%s'" % fn_name}
				_advance()
				if _peek()["type"] != TokenType.STRING:
					return {"ok": false, "error": "Predicate '%s' requires a string argument" % fn_name}
				var arg: String = _advance()["value"]
				if _peek()["type"] != TokenType.RPAREN:
					return {"ok": false, "error": "Expected ')' after argument to '%s'" % fn_name}
				_advance()
				return {"ok": true, "ast": {"kind": "call", "fn": fn_name, "arg": arg}}
			_:
				return {"ok": false, "error": "Unexpected token '%s' in condition" % str(tok["value"])}
