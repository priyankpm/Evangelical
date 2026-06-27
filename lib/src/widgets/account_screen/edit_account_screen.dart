import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:whiskers_flutter_app/src/view/login_page.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';
import '../../provider.dart';
import '../../styles/resources.dart';
import '../../styles/utils/app_styles.dart';
import '../../styles/utils/common_constants.dart';

class EditAccountScreen extends ConsumerStatefulWidget {
  const EditAccountScreen({super.key});

  @override
  ConsumerState<EditAccountScreen> createState() => _EditAccountScreenState();
}

class _EditAccountScreenState extends ConsumerState<EditAccountScreen> {
  late final Resources _res;
  // final TextEditingController _nameController = TextEditingController();
  final TextEditingController dobController = TextEditingController();
  final TextEditingController genderController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String? selectedGender;
  DateTime? selectedDateOfBirth;

  Future<void> _selectDateOfBirth() async {
    if (isLoading) return;
    FocusScope.of(context).unfocus();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDateOfBirth ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFFD7A86E),
              onPrimary: Colors.white,
              surface: _res.themes.paleGrey,
              onSurface: _res.themes.blackPure,
            ),
            dialogTheme: DialogThemeData(backgroundColor: _res.themes.paleGrey),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != selectedDateOfBirth) {
      setState(() {
        selectedDateOfBirth = picked;
        dobController.text = "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _res = ref.read(resourceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await loadData();
    });
  }

  Future<void> loadData() async {
    await ref.read(editAccountProvider.notifier).loadUserData(context);
    final editUserState = ref.watch(editAccountProvider);
    if ((editUserState.birthday ?? "").isNotEmpty) {
      final date = DateFormat("yyyy-MM-dd").parse(editUserState.birthday!);
      selectedDateOfBirth = date;
      dobController.text = "${date.day}/${date.month}/${date.year}";
    }
    if ((editUserState.gender ?? "").isNotEmpty) {
      final value = editUserState.gender!;
      selectedGender = value;
      genderController.text = value;
    }
    setState(() {});
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedDateOfBirth == null || selectedGender == null) return;

    FocusScope.of(context).unfocus();

    final birthdayIso = DateFormat('yyyy-MM-dd').format(selectedDateOfBirth!);

    final success = await ref
        .read(editAccountProvider.notifier)
        .updateUserData(
          context,
          birthday: birthdayIso,
          gender: selectedGender!,
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account updation failed! Please try again'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final editUserState = ref.watch(editAccountProvider);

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
            title: AppTextStyle().appbarText("Edit Account",context),
          ),
        ),
      ),
      body: editUserState.loading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  _res.themes.darkOrange,
                ),
              ),
            )
          : Container(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(loginBg),
                  fit: BoxFit.cover,
                ),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Form(
                    key: _formKey,
                    child: AbsorbPointer(
                      absorbing: isLoading,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Text(
                          //   "Full Name",
                          //   style: TextStyle(
                          //     fontSize: 16,
                          //     fontWeight: FontWeight.w600,
                          //     color: _res.themes.black120,
                          //   ),
                          // ),
                          // Padding(
                          //   padding: const EdgeInsets.symmetric(vertical: 10),
                          //   child: _buildNameField(),
                          // ),
                          // SizedBox(height: 16),
                          Text(
                            "Gender",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: _res.themes.black120,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: _buildGenderField(),
                          ),
                          SizedBox(height: 16),
                          Text(
                            "Date of Birth",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: _res.themes.black120,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: _buildDateOfBirthField(),
                          ),
                          Spacer(),
                          SafeArea(
                            top: false,
                            child: ContinueButton(
                              height: 55,
                              label: editUserState.updateLoading
                                  ? "Saving..."
                                  : "Save",
                              onTap: editUserState.updateLoading
                                  ? null
                                  : _onSave,
                              loading: editUserState.updateLoading,
                              enabled:
                                  !editUserState.updateLoading &&
                                  genderController.text.isNotEmpty &&
                                  dobController.text.isNotEmpty,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  // Widget _buildNameField() {
  //   return AppRoundedTextField(
  //     controller: _nameController,
  //     hintText: "Full Name",
  //     res: _res,
  //     keyboardType: TextInputType.emailAddress,
  //     validator: validateName,
  //     enabled: !isLoading,
  //   );
  // }

  Widget _buildGenderField() {
    return DropdownButtonFormField<String>(
      initialValue: selectedGender,
      validator: validateGender,
      hint: Text(
        "Select Gender",
        style: AppTextStyle().commonTextStyle(
          textColor: const Color(0XFF989898),
          fontSize: 15,
          appFontStyle: AppFontStyle.semibold,
        ),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0XFFDEDEDE),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        errorStyle: TextStyle(color: Colors.red),
      ),
      dropdownColor: Colors.white,
      icon: const Icon(Icons.arrow_drop_down),
      isExpanded: true,
      style: const TextStyle(color: Colors.black87, fontSize: 16),
      items: ['Male', 'Female'].map((String value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(
            value,
            style: AppTextStyle().commonTextStyle(
              textColor: _res.themes.blackPure,
              fontSize: 15,
              appFontStyle: AppFontStyle.semibold,
            ),
          ),
        );
      }).toList(),
      onChanged: isLoading
          ? null
          : (String? newValue) {
              FocusScope.of(context).unfocus();
              setState(() {
                selectedGender = newValue;
                genderController.text = newValue ?? '';
              });
            },
    );
  }

  Widget _buildDateOfBirthField() {
    return GestureDetector(
      onTap: isLoading ? null : _selectDateOfBirth,
      child: AbsorbPointer(
        child: AppRoundedTextField(
          controller: dobController,
          hintText: "Date of Birth",
          res: _res,
          enabled: !isLoading,
          validator: validateAge,
          suffixIcon: Icon(
            Icons.calendar_today,
            color: const Color(0XFF989898),
          ),
        ),
      ),
    );
  }
}
