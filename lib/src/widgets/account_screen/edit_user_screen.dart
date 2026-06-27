// import 'package:flutter/material.dart';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
//
// import '../../logger/log_handler.dart';
// import '../../provider.dart';
// import '../../styles/resources.dart';
// import '../common_widgets/New/CommonDropdown.dart';
// import '../common_widgets/New/background_paws.dart';
// import '../common_widgets/New/continue_button.dart';
// import '../common_widgets/back_button.dart';
// import '../../styles/res/app_themes.dart';
// import '../../styles/utils/app_styles.dart';
//
// class EditUserScreen extends ConsumerStatefulWidget {
//   const EditUserScreen({super.key});
//
//   @override
//   ConsumerState<EditUserScreen> createState() => _EditPetScreenState();
// }
//
// class _EditPetScreenState extends ConsumerState<EditUserScreen> {
//   late final Resources _res;
//   late Logger _logger;
//   final TextEditingController _nameController = TextEditingController();
//
//   @override
//   void initState() {
//     super.initState();
//     _logger = ref.read(loggerProvider);
//     _res = ref.read(resourceProvider);
//     _logger.i('EditPetScreenState: initState called');
//
//     // Load pet data when screen initializes
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       ref.read(editPetProvider.notifier).loadPetData();
//     });
//   }
//
//   @override
//   void dispose() {
//     _nameController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final editPetState = ref.watch(editPetProvider);
//     final editPetViewModel = ref.read(editPetProvider.notifier);
//
//     // Initialize text controller with current name
//     if (editPetState.petName != null &&
//         _nameController.text != editPetState.petName) {
//       _nameController.text = editPetState.petName!;
//     }
//
//     // Dropdown values
//     final months = List.generate(12, (index) => '${index + 1}');
//     final days = List.generate(31, (index) => '${index + 1}');
//     final currentYear = DateTime.now().year;
//     final years = List.generate(100, (index) => '${currentYear - index}');
//     final res = ref.read(resourceProvider);
//     return Scaffold(
//       appBar: AppBar(
//         toolbarHeight: 72,
//         backgroundColor: const Color(0xFFFFF3E0),
//         elevation: 0,
//
//         scrolledUnderElevation: 0,
//         centerTitle: true,
//         leading: commonBackButton(context),
//         title: Text(
//           'Edit User',
//           style: AppTextStyle().commonTextStyle(
//             fontSize: 20,
//             appFontStyle: AppFontStyle.bold,
//             textColor: res.themes.blackPure,
//           ),
//         ),
//       ),
//       body: BackgroundPaws(
//         child: SafeArea(
//           child: editPetState.loading && editPetState.petName == null
//               ? Center(
//             child: CircularProgressIndicator(
//               valueColor: AlwaysStoppedAnimation<Color>(
//                 _res.themes.lightOrange,
//               ),
//             ),
//           )
//               : Padding(
//             padding: const EdgeInsets.all(20),
//             child: Container(
//               height: MediaQuery.of(context).size.height,
//               child: SingleChildScrollView(
//                 child: Column(
//                   children: [
//                     const SizedBox(height: 40),
//
//                     // Scrollable content
//                     Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         // Pet Name Label
//                         Text(
//                           "Pet Name",
//                           style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                             color: _res.themes.black120,
//                           ),
//                         ),
//
//                         const SizedBox(height: 16),
//
//                         // Pet Name Field
//                         TextField(
//                           controller: _nameController,
//                           enabled: !editPetState.loading,
//                           decoration: InputDecoration(
//                             hintText: "Pet Name",
//                             border: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(12),
//                               borderSide: BorderSide(
//                                 color: _res.themes.grey100,
//                               ),
//                             ),
//                             filled: true,
//                             fillColor: _res.themes.paleGrey,
//                             focusedBorder: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(12),
//                               borderSide: BorderSide(
//                                 color: _res.themes.darkGolden,
//                                 width: 2,
//                               ),
//                             ),
//                             enabledBorder: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(12),
//                               borderSide: BorderSide(
//                                 color: _res.themes.grey100,
//                               ),
//                             ),
//                             disabledBorder: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(12),
//                               borderSide: BorderSide(
//                                 color: _res.themes.grey100.withOpacity(
//                                   0.5,
//                                 ),
//                               ),
//                             ),
//                             hintStyle: TextStyle(
//                               color: _res.themes.grey100,
//                             ),
//                             contentPadding: const EdgeInsets.symmetric(
//                               horizontal: 16,
//                               vertical: 16,
//                             ),
//                           ),
//                           onChanged: (value) =>
//                               editPetViewModel.updatePetName(value),
//                           style: TextStyle(
//                             color: _res.themes.black120,
//                             fontSize: 16,
//                           ),
//                           textAlign: TextAlign.left,
//                           // Close the keyboard whenever the user taps outside the field.
//                           onTapOutside: (event) =>
//                               FocusScope.of(context).unfocus(),
//                         ),
//                         const SizedBox(height: 32),
//
//                         // Date of Birth Label
//                         Text(
//                           "Date of Birth",
//                           style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                             color: _res.themes.black120,
//                           ),
//                         ),
//
//                         const SizedBox(height: 16),
//
//                         // Birthday Dropdowns
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.start,
//                           children: [
//                             CommonDropdown(
//                               hint: "MM",
//                               value: editPetState.month,
//                               items: months,
//                               onChanged: editPetState.loading
//                                   ? null
//                                   : (value) => editPetViewModel
//                                   .updateMonth(value),
//                               themes: _res.themes,
//                             ),
//                             const SizedBox(width: 10),
//                             CommonDropdown(
//                               hint: "DD",
//                               value: editPetState.day,
//                               items: days,
//                               onChanged: editPetState.loading
//                                   ? null
//                                   : (value) =>
//                                   editPetViewModel.updateDay(value),
//                               themes: _res.themes,
//                             ),
//                             const SizedBox(width: 10),
//                             CommonDropdown(
//                               hint: "YYYY",
//                               value: editPetState.year,
//                               items: years,
//                               onChanged: editPetState.loading
//                                   ? null
//                                   : (value) => editPetViewModel
//                                   .updateYear(value),
//                               themes: _res.themes,
//                             ),
//                           ],
//                         ),
//
//                         const SizedBox(height: 32),
//
//                         // Gender Label
//                         Text(
//                           "Gender",
//                           style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                             color: _res.themes.black120,
//                           ),
//                         ),
//
//                         const SizedBox(height: 16),
//
//                         // Gender Options
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.start,
//                           children: [
//                             _GenderOption(
//                               label: "Male",
//                               isSelected: editPetState.gender == "Male",
//                               onTap: editPetState.loading
//                                   ? null
//                                   : () => editPetViewModel.updateGender(
//                                 "Male",
//                               ),
//                               themes: _res.themes,
//                             ),
//                             const SizedBox(width: 16),
//                             _GenderOption(
//                               label: "Female",
//                               isSelected: editPetState.gender == "Female",
//                               onTap: editPetState.loading
//                                   ? null
//                                   : () => editPetViewModel.updateGender(
//                                 "Female",
//                               ),
//                               themes: _res.themes,
//                             ),
//                           ],
//                         ),
//
//                         const SizedBox(height: 32),
//                       ],
//                     ),
//                     SizedBox(
//                       height: MediaQuery.of(context).size.height * 0.2,
//                     ),
//                     // Save Button
//                     ContinueButton(
//                       label: editPetState.loading ? "Saving..." : "Save",
//                       onTap: editPetState.loading
//                           ? null
//                           : () async {
//                         if (!mounted) return;
//
//                         final error = await editPetViewModel
//                             .savePetData();
//
//                         if (!mounted) return;
//
//                         try {
//                           if (error != null) {
//                             ScaffoldMessenger.of(
//                               context,
//                             ).showSnackBar(
//                               SnackBar(
//                                 content: Text(error),
//                                 backgroundColor: Colors.red,
//                                 duration: const Duration(
//                                   seconds: 2,
//                                 ),
//                               ),
//                             );
//                           } else {
//                             editPetViewModel.navigateBack();
//                             ScaffoldMessenger.of(
//                               context,
//                             ).showSnackBar(
//                               SnackBar(
//                                 content: Text(
//                                   'Pet data saved successfully',
//                                 ),
//                                 backgroundColor: Colors.green,
//                                 duration: const Duration(
//                                   seconds: 2,
//                                 ),
//                               ),
//                             );
//                           }
//                         } catch (e) {
//                           // Widget was disposed, ignore SnackBar
//                           _logger.w('Could not show SnackBar: $e');
//                         }
//                       },
//                       loading: editPetState.loading,
//                       enabled: !editPetState.loading,
//                     ),
//                     SizedBox(height: 20),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // Gender Option Widget with gradient styling
// class _GenderOption extends StatelessWidget {
//   final String label;
//   final bool isSelected;
//   final VoidCallback? onTap;
//   final AppThemes themes;
//
//   const _GenderOption({
//     required this.label,
//     required this.isSelected,
//     required this.onTap,
//     required this.themes,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         width: 130,
//         padding: const EdgeInsets.symmetric(vertical: 10),
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             colors: isSelected
//                 ? [
//               const Color.fromRGBO(255, 210, 136, 0.5),
//               const Color.fromRGBO(177, 86, 0, 0.5),
//             ]
//                 : [
//               const Color.fromRGBO(255, 210, 136, 0.3),
//               const Color.fromRGBO(177, 86, 0, 0.3),
//             ],
//             begin: Alignment.centerLeft,
//             end: Alignment.centerRight,
//           ),
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(
//             color: isSelected
//                 ? const Color.fromRGBO(177, 86, 0, 0.8)
//                 : themes.grey100,
//             width: isSelected ? 2 : 1.5,
//           ),
//           boxShadow: isSelected
//               ? [
//             BoxShadow(
//               color: const Color.fromRGBO(177, 86, 0, 0.2),
//               blurRadius: 6,
//               offset: const Offset(0, 3),
//             ),
//           ]
//               : [],
//         ),
//         child: Center(
//           child: Text(
//             label,
//             style: TextStyle(
//               fontSize: 16,
//               fontWeight: FontWeight.w500,
//               color: isSelected ? themes.blackPure : themes.black120,
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
