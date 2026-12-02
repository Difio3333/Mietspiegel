/// Validation issues. All problems in an input are collected, so a UI can show
/// them together and jump to the right questionnaire step via [subject].
library;

enum IssueCode {
  /// Area outside the Mietspiegel's scope (20-160 m² in 2025).
  areaOutOfScope,

  /// Construction period id does not exist in this edition.
  unknownPeriod,

  /// An option / deviation / operating-cost id that the data file lacks.
  unknownId,

  /// A group requiring exactly one choice has none.
  missingChoice,

  /// A group allowing at most one choice has several.
  tooManyChoices,

  /// Option not allowed for this construction period.
  periodNotAllowed,

  /// Option needs a precondition flag that is not set.
  missingPrecondition,

  /// Table 5 deviation has the wrong sign or exceeds its "bis zu" limit.
  deviationOutOfBounds,

  /// Two Table 5 deviations that exclude each other were both given.
  conflictingDeviations,
}

class ValidationIssue {
  const ValidationIssue(this.code, this.subject, this.message);

  final IssueCode code;

  /// The group, option, deviation or field the issue is about.
  final String subject;

  /// Developer-facing explanation (the UI should localise via [code]).
  final String message;

  @override
  String toString() => '${code.name}($subject): $message';
}

class MietspiegelValidationException implements Exception {
  MietspiegelValidationException(this.issues);
  final List<ValidationIssue> issues;

  @override
  String toString() =>
      'MietspiegelValidationException:\n  ${issues.join('\n  ')}';
}
