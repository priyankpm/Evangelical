import 'package:freezed_annotation/freezed_annotation.dart';

part 'account_model.freezed.dart';

@freezed
class AccountModel with _$AccountModel {
  const factory AccountModel({
    @Default('') String userName,
    @Default('') String userEmail,
    @Default(false) bool isLoading,
  }) = _AccountModel;

  @override
  // TODO: implement isLoading
  bool get isLoading => throw UnimplementedError();

  @override
  // TODO: implement userEmail
  String get userEmail => throw UnimplementedError();

  @override
  // TODO: implement userName
  String get userName => throw UnimplementedError();

}

