import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/models/faq_model.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/base_viewmodel.dart';

class FaqViewModel extends BaseViewModel<FaqState> {
  FaqViewModel(this.ref) : super(FaqState.initial());

  final Ref ref;

  @override
  Future<void> init({String docId = ''}) async {
    // Context will be provided when fetchFaqs is called from the screen
  }

  @override
  void notifyChanges(FaqState model) {
    state = model;
  }

  Future<void> fetchFaqs(BuildContext context) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final supabaseService = ref.read(supabaseServiceProvider);

      final response = await supabaseService.get(
        context,
        functionName: 'faqs',
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          state = state.copyWith(
            isLoading: false,
            error: response['error'].toString(),
          );
          return;
        }

        final data = response['data'] as List<dynamic>?;
        if (data != null) {
          final faqs = data
              .map((item) => FaqModel.fromJson(item as Map<String, dynamic>))
              .toList();

          state = state.copyWith(
            faqs: faqs,
            isLoading: false,
            error: null,
          );
          log('✅ FAQs loaded: ${faqs.length} items');
        } else {
          state = state.copyWith(
            isLoading: false,
            error: 'Invalid response format',
          );
        }
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to fetch FAQs',
        );
      }
    } catch (e) {
      log('❌ Error fetching FAQs: $e');
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh(BuildContext context) async {
    await fetchFaqs(context);
  }
}

class FaqState {
  final List<FaqModel> faqs;
  final bool isLoading;
  final String? error;

  const FaqState({
    required this.faqs,
    required this.isLoading,
    this.error,
  });

  factory FaqState.initial() {
    return const FaqState(
      faqs: [],
      isLoading: false,
      error: null,
    );
  }

  FaqState copyWith({
    List<FaqModel>? faqs,
    bool? isLoading,
    String? error,
  }) {
    return FaqState(
      faqs: faqs ?? this.faqs,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

