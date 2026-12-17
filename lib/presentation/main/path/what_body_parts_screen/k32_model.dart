  import '../../../../core/models/body_parts_model.dart';
  import 'package:json_annotation/json_annotation.dart';

  part 'k32_model.g.dart';
  @JsonSerializable()
class K32Model {
  final BodyPartsModel bodyPartsModel;
  final String subtitle;

  K32Model(this.bodyPartsModel, this.subtitle);

  factory K32Model.fromJson (Map<String, dynamic> json) => _$K32ModelFromJson(json);
  Map<String, dynamic> toJson() => _$K32ModelToJson(this);
}

/// What the person actually chose on a body part. [BodyPartsModel.whatHurtsKeys]
/// lists every option of that part, never the choice: the choice is
/// [K32Model.subtitle], a word in the language used when the entry was made.
extension ChosenSensation on K32Model {
  /// The translation key of the chosen sensation (the word itself when it has
  /// no key), or null when only the body part was marked. Pass [translations]
  /// (the language files) where `.tr()` is not available, and to recognise an
  /// entry written in another language.
  String? sensation([Iterable<Map<String, dynamic>> translations = const []]) {
    final chosen = subtitle.trim();
    final model = bodyPartsModel;
    if (chosen.isEmpty || chosen == model.bodyPart) return null;
    final keys = model.whatHurtsKeys ?? const <String>[];
    final aligned = keys.length == model.whatHurts.length;
    final i = model.whatHurts.indexWhere((w) => w.toString() == chosen);
    if (aligned && i >= 0) return keys[i];
    for (final key in keys) {
      if (translations.any((t) => t[key] == chosen)) return key;
    }
    if (aligned && translations.isEmpty) {
      final j = model.localizedWhatHurts.indexOf(chosen);
      if (j >= 0) return keys[j];
    }
    return chosen;
  }
}
