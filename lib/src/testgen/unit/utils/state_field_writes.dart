import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// Whether an action whose body is [bodySource] sets the state field [field]
/// on every successful run, so a generated test may assert it is there.
///
/// `true` for an unknown body. A field set on one side of a condition only
/// (`verified ? current : current.copyWith(message: …)`) does not count.
bool alwaysSets(String? bodySource, String field) {
  if (bodySource == null) return true;
  final parsed = parseString(
    content: 'f() $bodySource',
    throwIfDiagnostics: false,
  );
  final writes = _FieldWrites(field);
  parsed.unit.visitChildren(writes);
  if (!writes.found) return bodySource.contains(field);
  return writes.unconditional;
}

class _FieldWrites extends RecursiveAstVisitor<void> {
  _FieldWrites(this.field);

  final String field;
  bool found = false;
  bool unconditional = false;

  @override
  void visitArgumentList(ArgumentList node) {
    super.visitArgumentList(node);
    for (final AstNode argument in node.arguments) {
      final label = argument.beginToken;
      if (label.lexeme != field || label.next?.lexeme != ':') continue;
      found = true;
      final isCleared = argument.endToken.lexeme == 'null';
      if (!isCleared && !_isConditional(argument)) unconditional = true;
    }
  }

  bool _isConditional(AstNode node) {
    for (AstNode? at = node; at != null; at = at.parent) {
      if (at is ConditionalExpression ||
          at is SwitchExpression ||
          at is SwitchStatement ||
          at is CatchClause) {
        return true;
      }
      if (at is IfStatement && !_isLifecycleGuard(at)) return true;
    }
    return false;
  }

  bool _isLifecycleGuard(IfStatement node) {
    final condition = node.expression.toSource();
    return condition.contains('mounted') || condition.contains('isClosed');
  }
}
