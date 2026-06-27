import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:whiskers_flutter_app/src/models/faq_model.dart';
// import 'package:whiskers_flutter_app/src/models/faq_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/viewmodel/faq_viewmodel.dart';
// import 'package:whiskers_flutter_app/src/viewmodel/faq_viewmodel.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/generic_dog_paw_widget.dart';
import '../../common_utility/common_utility.dart'
    show profileDogPawMidLeftSvg, profileDogPawDownLeftSvg, profileDogPawMidSvg;
import '../../styles/utils/app_styles.dart';
import '../../styles/utils/common_constants.dart';

class FaqScreen extends ConsumerWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // return SizedBox();
    final res = ref.read(resourceProvider);
    final faqViewModel = ref.watch(faqViewModelProvider.notifier);
    final faqState = ref.watch(faqViewModelProvider);

    // Fetch FAQs when screen is first built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (faqState.faqs.isEmpty && !faqState.isLoading) {
        faqViewModel.fetchFaqs(context);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statusBarHandler).setStatusBarColor(res.themes.pureWhite);
    });

    return Scaffold(
      backgroundColor: res.themes.avatarsPlaceholderPureWhite,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(72),
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(appbarBg),
              fit: BoxFit.fill,
            ),
          ),
          child: AppBar(
            toolbarHeight: 72,
            surfaceTintColor: Colors.transparent,
            backgroundColor: Colors.transparent,
            elevation: 0,
            systemOverlayStyle: systemUiOverlayStyle,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: commonBackButton(context),
            title: AppTextStyle().appbarText('FAQs',context),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage(loginBg), fit: BoxFit.cover),
        ),
        height: MediaQuery.of(context).size.height,
        child: _buildBody(context, res, faqState, ref),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    Resources res,
    FaqState faqState,
    WidgetRef ref,
  ) {
    if (faqState.isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: res.themes.darkOrange,
          strokeWidth: 3,
        ),
      );
    }

    if (faqState.error != null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(res.appPixels.dp024),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Error loading FAQs',
                style: res.themes.appStyle.black60016,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: res.appPixels.dp018),
              Text(
                faqState.error!,
                style: res.themes.appStyle.black40016,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: res.appPixels.dp024),
              ElevatedButton(
                onPressed: () {
                  ref.read(faqViewModelProvider.notifier).fetchFaqs(context);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (faqState.faqs.isEmpty) {
      return Center(
        child: Text('No FAQs available', style: res.themes.appStyle.black40016),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: res.appPixels.dp024),
      child: Column(
        children: [
          SizedBox(height: res.appPixels.dp036),

          // FAQ Items
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: faqState.faqs.length,
            itemBuilder: (context, index) {
              return _buildFaqTile(context, res, faqState.faqs[index], index);
            },
          ),

          SizedBox(height: res.appPixels.dp036),
        ],
      ),
    );
  }

  Widget _buildFaqTile(
    BuildContext context,
    Resources res,
    FaqModel item,
    int index,
  ) {
    return Container(
      margin: EdgeInsets.only(
        top: index == 0 ? 0 : res.appPixels.dp018,
        bottom: res.appPixels.dp005,
      ),
      decoration: BoxDecoration(
        color: res.themes.enabled1Dark,
        borderRadius: BorderRadius.circular(res.appPixels.dp018),
        border: Border.all(color: res.themes.grey100.withValues(alpha: 0.5)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          unselectedWidgetColor: res.themes.fillsBlackDefault,
        ),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: EdgeInsets.symmetric(
            horizontal: res.appPixels.dp018,
            vertical: res.appPixels.dp005,
          ),
          childrenPadding: EdgeInsets.only(
            left: res.appPixels.dp018,
            right: res.appPixels.dp018,
            bottom: res.appPixels.dp012,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(res.appPixels.dp018),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(res.appPixels.dp018),
          ),
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          iconColor: res.themes.darkOrange,
          collapsedIconColor: res.themes.fillsBlackDefault,
          title: Text(
            item.question,
            style: AppTextStyle().commonTextStyle(
              fontSize: 14,
              textColor: res.themes.fillsBlackDefault,
              appFontStyle: AppFontStyle.bold,
            ),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(top: res.appPixels.dp005),
                child: _buildAnswerText(item.answer, res),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerText(String text, Resources res) {
    final List<TextSpan> spans = [];
    final RegExp urlRegex = RegExp(
      r'((https?:\/\/)|(www\.))[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)',
      caseSensitive: false,
    );

    int start = 0;
    for (final Match match in urlRegex.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(
          text: text.substring(start, match.start),
          style: AppTextStyle().commonTextStyle(
            fontSize: 14,
            textColor: res.themes.black120,
            appFontStyle: AppFontStyle.regular,
            height: 1.6,
          ),
        ));
      }

      final url = match.group(0)!;
      spans.add(TextSpan(
        text: url,
        style: AppTextStyle().commonTextStyle(
          fontSize: 14,
          textColor: res.themes.darkOrange,
          appFontStyle: AppFontStyle.bold,
          height: 1.6,
          decoration: TextDecoration.underline,
        ),
        recognizer: TapGestureRecognizer()
          ..onTap = () async {
            final uri = Uri.tryParse(url.startsWith('http') ? url : 'https://$url');
            if (uri != null && await canLaunchUrl(uri)) {
              await launchUrl(uri);
            }
          },
      ));
      start = match.end;
    }

    if (start < text.length) {
      spans.add(TextSpan(
        text: text.substring(start),
        style: AppTextStyle().commonTextStyle(
          fontSize: 14,
          textColor: res.themes.black120,
          appFontStyle: AppFontStyle.regular,
          height: 1.6,
        ),
      ));
    }

    return RichText(
      text: TextSpan(children: spans),
    );
  }
}
