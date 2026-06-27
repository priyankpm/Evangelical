import 'dart:developer';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';

import '../../common_utility/route_paths.dart';
import '../../styles/utils/common_constants.dart';

class MyPlans extends ConsumerStatefulWidget {
  const MyPlans({super.key});

  @override
  ConsumerState<MyPlans> createState() => _MyPlansState();
}

class _MyPlansState extends ConsumerState<MyPlans> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            title: AppTextStyle().appbarText("My Plans", context),
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(loginBg),
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
