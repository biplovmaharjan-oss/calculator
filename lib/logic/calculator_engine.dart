/// A small, dependency-free expression evaluator for the calculator.
///
/// Supports: + - × ÷ , decimals, a postfix % (percent) operator, and a
/// leading unary minus. Uses the shunting-yard algorithm so operator
/// precedence is handled correctly (2 + 3 × 4 == 14, not 20).
library;

class CalculatorException implements Exception {
  const CalculatorException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Display glyphs used by the keypad.
class Op {
  static const String add = '+';
  static const String subtract = '−'; // U+2212 minus sign
  static const String multiply = '×';
  static const String divide = '÷';
  static const String percent = '%';

  static const Set<String> all = {add, subtract, multiply, divide};

  static int precedence(String op) {
    switch (op) {
      case add:
      case subtract:
        return 1;
      case multiply:
      case divide:
        return 2;
      default:
        throw CalculatorException('Unknown operator "$op"');
    }
  }
}

sealed class _Token {
  const _Token();
}

class _NumberToken extends _Token {
  const _NumberToken(this.value);
  final double value;
}

class _OperatorToken extends _Token {
  const _OperatorToken(this.symbol);
  final String symbol;
}

class CalculatorEngine {
  const CalculatorEngine._();

  /// Evaluates [expression] and returns the numeric result.
  ///
  /// Throws [CalculatorException] for malformed input or division by zero.
  static double evaluate(String expression) {
    final tokens = _tokenize(expression);
    if (tokens.isEmpty) throw const CalculatorException('Empty expression');
    return _evaluateTokens(tokens);
  }

  /// Evaluates and formats in one step. Returns `null` when the expression is
  /// incomplete (e.g. a trailing operator) so the UI can stay quiet.
  static String? tryEvaluateToString(String expression) {
    try {
      return format(evaluate(expression));
    } on CalculatorException {
      return null;
    }
  }

  static List<_Token> _tokenize(String expression) {
    final tokens = <_Token>[];
    final buffer = StringBuffer();

    void flushNumber() {
      if (buffer.isEmpty) return;
      final text = buffer.toString();
      final value = double.tryParse(text);
      if (value == null) throw CalculatorException('Invalid number "$text"');
      tokens.add(_NumberToken(value));
      buffer.clear();
    }

    for (var i = 0; i < expression.length; i++) {
      final char = expression[i];

      if (char == ' ' || char == ',') continue;

      if (_isDigit(char) || char == '.') {
        if (char == '.' && buffer.toString().contains('.')) {
          throw const CalculatorException('Malformed number');
        }
        buffer.write(char);
        continue;
      }

      if (char == Op.percent) {
        flushNumber();
        if (tokens.isEmpty || tokens.last is! _NumberToken) {
          throw const CalculatorException('"%" must follow a number');
        }
        final n = tokens.removeLast() as _NumberToken;
        tokens.add(_NumberToken(n.value / 100));
        continue;
      }

      if (Op.all.contains(char) || char == '-') {
        final symbol = char == '-' ? Op.subtract : char;

        // Leading minus, or a minus straight after another operator, is unary.
        final isUnary = buffer.isEmpty &&
            (tokens.isEmpty || tokens.last is _OperatorToken) &&
            symbol == Op.subtract;
        if (isUnary) {
          buffer.write('-');
          continue;
        }

        flushNumber();
        if (tokens.isEmpty || tokens.last is _OperatorToken) {
          throw CalculatorException('Misplaced operator "$symbol"');
        }
        tokens.add(_OperatorToken(symbol));
        continue;
      }

      throw CalculatorException('Unexpected character "$char"');
    }

    flushNumber();

    if (tokens.isNotEmpty && tokens.last is _OperatorToken) {
      throw const CalculatorException('Expression ends with an operator');
    }
    return tokens;
  }

  /// Shunting-yard: convert to RPN, then fold.
  static double _evaluateTokens(List<_Token> tokens) {
    final output = <_Token>[];
    final operators = <_OperatorToken>[];

    for (final token in tokens) {
      if (token is _OperatorToken) {
        while (operators.isNotEmpty &&
            Op.precedence(operators.last.symbol) >=
                Op.precedence(token.symbol)) {
          output.add(operators.removeLast());
        }
        operators.add(token);
      } else {
        output.add(token);
      }
    }
    while (operators.isNotEmpty) {
      output.add(operators.removeLast());
    }

    final stack = <double>[];
    for (final token in output) {
      if (token is _NumberToken) {
        stack.add(token.value);
      } else if (token is _OperatorToken) {
        if (stack.length < 2) {
          throw const CalculatorException('Malformed expression');
        }
        final b = stack.removeLast();
        final a = stack.removeLast();
        stack.add(_apply(a, b, token.symbol));
      }
    }

    if (stack.length != 1) throw const CalculatorException('Malformed expression');
    final result = stack.single;
    if (result.isNaN || result.isInfinite) {
      throw const CalculatorException('Result is undefined');
    }
    return result;
  }

  static double _apply(double a, double b, String op) {
    switch (op) {
      case Op.add:
        return a + b;
      case Op.subtract:
        return a - b;
      case Op.multiply:
        return a * b;
      case Op.divide:
        if (b == 0) throw const CalculatorException("Can't divide by zero");
        return a / b;
      default:
        throw CalculatorException('Unknown operator "$op"');
    }
  }

  static bool _isDigit(String char) {
    final code = char.codeUnitAt(0);
    return code >= 0x30 && code <= 0x39;
  }

  /// Formats a result for display: integers show without ".0", floats are
  /// trimmed of trailing zeros, very large/small values fall back to exponent.
  static String format(double value) {
    if (value == 0) return '0'; // avoids "-0"

    final magnitude = value.abs();
    if (magnitude >= 1e12 || magnitude < 1e-9) {
      return value.toStringAsExponential(6).replaceAll('e+', 'e');
    }

    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    var text = value.toStringAsFixed(10);
    text = text.replaceAll(RegExp(r'0+$'), '');
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    return text;
  }
}
