import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../common_utility/common_utility.dart';
import '../../styles/resources.dart';
import '../../styles/utils/app_styles.dart';
import 'back_button.dart';

class ProfileAppBar extends StatelessWidget {
  const ProfileAppBar({
    required this.res,
    required this.backArrowCallback,
    required this.settingArrowCallback,
    super.key,
  });

  final Resources res;
  final VoidCallback backArrowCallback;
  final VoidCallback settingArrowCallback;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 13, top: 37),
      child: SizedBox(
        height: 30,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            commonBackButton(context, onPressed: backArrowCallback,),
            SizedBox(width: 107),
            Text(
              myProfileString,
              style: AppTextStyle().commonTextStyle(
                fontSize: 20,
                appFontStyle: AppFontStyle.bold,
                textColor: res.themes.blackPure,
              ),
            ),
            const Spacer(),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                icon: Icon(
                  Icons.settings_outlined,
                  color: res.themes.blackPure,
                ),
                onPressed: settingArrowCallback,
              ),
            ),
            SizedBox(width: 32),
          ],
        ),
      ),
    );
  }
}
