import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/calculator_engine.dart';
import '../services/auth_service.dart';
import '../services/history_service.dart';
import '../theme.dart';
import '../widgets/calc_button.dart';
import 'history_screen.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.authService,
    required this.historyService,
  });

  final AuthService authService;
  final HistoryService historyService;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expression = '';
  String _preview = '';
  String? _errorText;

  /// True right after "=", so the next digit starts a fresh expression while
  /// the next operator continues from the result.
  bool _justEvaluated = false;

  static const Set<String> _operators = {
    Op.add,
    Op.subtract,
    Op.multiply,
    Op.divide,
  };

  void _refreshPreview() {
    if (_expression.isEmpty) {
      _preview = '';
      return;
    }
    final result = CalculatorEngine.tryEvaluateToString(_expression);
    // Hide the preview when it just echoes the input (e.g. "42").
    _preview = (result == null || result == _expression) ? '' : result;
  }

  void _append(String token) {
    setState(() {
      _errorText = null;

      if (_justEvaluated) {
        // Digits and "." restart; operators chain off the previous answer.
        if (!_operators.contains(token) && token != Op.percent) {
          _expression = '';
        }
        _justEvaluated = false;
      }

      if (_operators.contains(token)) {
        if (_expression.isEmpty) {
          if (token != Op.subtract) return; // allow a leading minus only
        } else if (_operators.contains(_expression[_expression.length - 1])) {
          // Replace a trailing operator rather than stacking them.
          _expression = _expression.substring(0, _expression.length - 1);
        }
      }

      if (token == '.') {
        final lastNumber = _currentNumber();
        if (lastNumber.contains('.')) return;
        if (lastNumber.isEmpty) {
          _expression += '0';
        }
      }

      _expression += token;
      _refreshPreview();
    });
  }

  /// The digits typed since the last operator — used for "." and 0-guards.
  String _currentNumber() {
    var index = _expression.length;
    while (index > 0 && !_operators.contains(_expression[index - 1])) {
      index--;
    }
    return _expression.substring(index);
  }

  void _backspace() {
    setState(() {
      _errorText = null;
      _justEvaluated = false;
      if (_expression.isNotEmpty) {
        _expression = _expression.substring(0, _expression.length - 1);
      }
      _refreshPreview();
    });
  }

  void _clear() {
    setState(() {
      _expression = '';
      _preview = '';
      _errorText = null;
      _justEvaluated = false;
    });
  }

  Future<void> _evaluate() async {
    if (_expression.isEmpty) return;

    final String formatted;
    try {
      formatted = CalculatorEngine.format(CalculatorEngine.evaluate(_expression));
    } on CalculatorException catch (e) {
      HapticFeedback.heavyImpact();
      setState(() {
        _errorText = e.message;
        _preview = '';
      });
      return;
    }

    final solved = _expression;
    setState(() {
      _expression = formatted;
      _preview = '';
      _errorText = null;
      _justEvaluated = true;
    });

    // Fire-and-await the write, but never block the UI on a failure.
    try {
      await widget.historyService.add(expression: solved, result: formatted);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't save to history — offline?")),
      );
    }
  }

  Future<void> _openHistory() async {
    final reused = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => HistoryScreen(historyService: widget.historyService),
      ),
    );
    if (reused == null || !mounted) return;
    setState(() {
      _expression = reused;
      _justEvaluated = false;
      _errorText = null;
      _refreshPreview();
    });
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Sign out?'),
        content: const Text(
          'Your history stays saved and will be here when you sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out',
                style: TextStyle(color: AppTheme.accent)),
          ),
        ],
      ),
    );
    if (shouldSignOut ?? false) {
      await widget.authService.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.authService.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculator'),
        actions: [
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history_rounded),
            onPressed: _openHistory,
          ),
          PopupMenuButton<String>(
            color: AppTheme.surface,
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (value) {
              if (value == 'signOut') _confirmSignOut();
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Text(
                  email,
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 13),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'signOut',
                child: Text('Sign out'),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildDisplay()),
            _buildKeypad(),
          ],
        ),
      ),
    );
  }

  Widget _buildDisplay() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      alignment: Alignment.bottomRight,
      child: SingleChildScrollView(
        reverse: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(
              _expression.isEmpty ? '0' : _expression,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: _expression.length > 14 ? 34 : 46,
                fontWeight: FontWeight.w300,
                letterSpacing: -1,
                height: 1.15,
                color: _expression.isEmpty
                    ? AppTheme.textMuted
                    : AppTheme.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: _errorText != null
                  ? Text(
                      _errorText!,
                      key: const ValueKey('error'),
                      style: const TextStyle(
                          color: AppTheme.danger, fontSize: 15),
                    )
                  : Text(
                      _preview.isEmpty ? '' : '= $_preview',
                      key: ValueKey('preview_$_preview'),
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 22,
                        fontWeight: FontWeight.w400,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final rows = <List<Widget>>[
      [
        CalcButton(
          label: 'AC',
          style: CalcButtonStyle.function,
          onTap: _clear,
        ),
        CalcButton(
          label: '',
          icon: Icons.backspace_outlined,
          style: CalcButtonStyle.function,
          onTap: _backspace,
          onLongPress: _clear,
        ),
        CalcButton(
          label: Op.percent,
          style: CalcButtonStyle.function,
          onTap: () => _append(Op.percent),
        ),
        CalcButton(
          label: Op.divide,
          style: CalcButtonStyle.operator,
          onTap: () => _append(Op.divide),
        ),
      ],
      [
        _digit('7'),
        _digit('8'),
        _digit('9'),
        CalcButton(
          label: Op.multiply,
          style: CalcButtonStyle.operator,
          onTap: () => _append(Op.multiply),
        ),
      ],
      [
        _digit('4'),
        _digit('5'),
        _digit('6'),
        CalcButton(
          label: Op.subtract,
          style: CalcButtonStyle.operator,
          onTap: () => _append(Op.subtract),
        ),
      ],
      [
        _digit('1'),
        _digit('2'),
        _digit('3'),
        CalcButton(
          label: Op.add,
          style: CalcButtonStyle.operator,
          onTap: () => _append(Op.add),
        ),
      ],
      [
        _digit('0'),
        _digit('.'),
        CalcButton(
          label: '',
          icon: Icons.history_rounded,
          style: CalcButtonStyle.function,
          onTap: _openHistory,
        ),
        CalcButton(
          label: '=',
          style: CalcButtonStyle.equals,
          onTap: _evaluate,
        ),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  for (final button in row)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: AspectRatio(aspectRatio: 1.25, child: button),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _digit(String value) =>
      CalcButton(label: value, onTap: () => _append(value));
}
