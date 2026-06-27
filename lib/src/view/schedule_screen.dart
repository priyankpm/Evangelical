import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_showcase.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';

import '../models/schedule_reminder_model.dart';
import '../provider.dart';
import '../services/SharedPreferencesService.dart';
import '../styles/resources.dart';
import '../styles/utils/common_constants.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  late final Resources _res;

  final TextEditingController _addNameController = TextEditingController();
  TimeOfDay? _selectedTime;
  DateTime? _selectedDate; // Added for user reminders

  String? _petName;
  String? _userId;
  String? _petId;
  bool _scheduleShowcaseShown = false;

  // Pet schedule options
  final List<String> _petScheduleOptions = [
    'Pray Time',
    'Sleep Time',
    'Wake Up Time',
    'Meal Time',
  ];

  // Showcase keys
  final GlobalKey _tabKey = GlobalKey();
  final GlobalKey _addReminderKey = GlobalKey();
  final GlobalKey _timePickerKey = GlobalKey();
  final GlobalKey _addButtonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _res = ref.read(resourceProvider);
    _loadPetNameAndIds();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkAndShowScheduleShowcase();
    });
  }

  bool showcaseChecking = true;

  Future<void> _checkAndShowScheduleShowcase() async {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);
    final scheduleState = ref.read(scheduleProvider);
    if (showcaseManager.shouldShowScheduleScreenShowcase() &&
        scheduleState.yourReminder.isEmpty &&
        scheduleState.petReminder.isEmpty &&
        !_scheduleShowcaseShown) {
      _addNameController.text = 'Wake Up Time';
      _selectedTime = const TimeOfDay(hour: 8, minute: 0);

      ref.read(scheduleProvider.notifier).switchTab(1);

      await Future.delayed(const Duration(milliseconds: 500));
      showcaseChecking = false;
      setState(() {});
      if (mounted) {
        _scheduleShowcaseShown = true;
        showcaseManager.setShowcaseRunning(true);
        ShowcaseView.get().startShowCase([
          _tabKey,
          _addReminderKey,
          _timePickerKey,
          _addButtonKey,
        ]);
      }
    } else {
      showcaseChecking = false;
      setState(() {});
    }
  }

  Future<void> _loadPetNameAndIds() async {
    final service = SharedPreferencesService();
    final name = await service.getPetName();
    final userId = await service.getUserId();

    setState(() {
      _petName = name ?? "Cat";
      _userId = userId;
      _petId = '';
    });

    // Initialize the provider with user/pet IDs after loading
    if (_userId != null && _petId != null) {
      ref.read(scheduleProvider.notifier).init();
    }
  }

  @override
  void dispose() {
    _addNameController.dispose();
    super.dispose();
  }

  void _clearInputs() {
    _addNameController.clear();
    _selectedTime = null;
    _selectedDate = null;
  }

  Future<void> _showDatePicker() async {
    final showcaseState = ref.read(showcaseFlowProvider);
    if (showcaseState.isShowcaseRunning) {
      return;
    }

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(), // Only future dates
      lastDate: DateTime.now().add(const Duration(days: 365)),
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

    if (pickedDate != null) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  Future<void> _showTimePicker() async {
    // Don't open time picker if showcase is running
    final showcaseState = ref.read(showcaseFlowProvider);
    if (showcaseState.isShowcaseRunning) {
      return;
    }

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: Theme(
            data: Theme.of(context).copyWith(
              timePickerTheme: TimePickerThemeData(
                backgroundColor: _res.themes.paleGrey,
                hourMinuteColor: _res.themes.greyLight,
                hourMinuteTextColor: _res.themes.blackPure,
                dialHandColor: const Color(0xFFD7A86E),
                dayPeriodColor: const Color(0xFFD7A86E),
                dialBackgroundColor: _res.themes.greyLight,
                dialTextColor: _res.themes.blackPure,
                entryModeIconColor: const Color(0xFFD7A86E),
              ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFD7A86E),
                ),
              ),
            ),
            child: child!,
          ),
        );
      },
    );

    if (pickedTime != null) {
      setState(() {
        _selectedTime = pickedTime;
      });
    }
  }

  Future<void> _addNewReminder() async {
    final notifier = ref.read(scheduleProvider.notifier);
    final scheduleState = ref.read(scheduleProvider);
    String reminderFor = scheduleState.selectedTab == 0 ? 'user' : 'pet';

    if (_addNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please ${scheduleState.selectedTab == 0 ? 'enter' : 'select'} a title',
          ),
        ),
      );
      return;
    }

    if (scheduleState.selectedTab == 0 && _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a date for your reminder')),
      );
      return;
    }

    if (_selectedTime == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a time')));
      return;
    }

    if (scheduleState.selectedTab == 0) {
      final now = DateTime.now();
      final selectedDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );
      if (!selectedDateTime.isAfter(now)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select a future date and time.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    int hour = _selectedTime!.hourOfPeriod;
    if (hour == 0) hour = 12;
    bool isAM = _selectedTime!.period == DayPeriod.am;

    final success = await notifier.addReminder(
      _addNameController.text,
      hour.toString(),
      _selectedTime!.minute.toString().padLeft(2, '0'),
      isAM,
      context,
      reminderFor: reminderFor,
      reminderDate: _selectedDate,
    );
    if (!mounted) return;
    final state = ref.read(scheduleProvider);
    if (state.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.errorMessage!)));
    } else if (success) {
      _clearInputs();
      final showcaseManager = ref.read(showcaseFlowProvider.notifier);
      await showcaseManager.completeScheduleScreenShowcase(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Great! ${scheduleState.selectedTab == 0 ? "Reminder" : "Schedule"} added for ${scheduleState.selectedTab == 0 ? "you" : "$_petName"}!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }

      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheduleState = ref.watch(scheduleProvider);
    final showcaseState = ref.watch(showcaseFlowProvider);
    final bool isShowcaseRunning = showcaseState.isShowcaseRunning;

    if (scheduleState.loading || showcaseChecking) {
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
              leading: commonBackButton(context),
              centerTitle: true,
              title: Text(
                "Schedule",
                style: AppTextStyle().commonTextStyle(
                  fontSize: 20,
                  appFontStyle: AppFontStyle.bold,
                  textColor: _res.themes.blackPure,
                ),
              ),
            ),
          ),
        ),
        body: Center(
          child: CircularProgressIndicator(color: _res.themes.darkOrange),
        ),
      );
    }

    final reminders = scheduleState.currentReminders;

    return PopScope(
      canPop: isShowcaseRunning ? false : true,
      child: Scaffold(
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
              scrolledUnderElevation: 0,
              leading: commonBackButton(context),
              centerTitle: true,
              title: AppTextStyle().appbarText("Schedule", context),
            ),
          ),
        ),
        body: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(loginBg),
                fit: BoxFit.cover,
              ),
            ),
            child: SlidableAutoCloseBehavior(
              closeWhenOpened: true,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                children: [
                  // Tab Section with Showcase
                  AppShowcase.commonShowcase(
                    context: context,
                    ref: ref,
                    showcaseKey: _tabKey,
                    title: 'Reminder Type',
                    description:
                        "Let's add a wake-up schedule for $_petName! Make sure you're on the '$_petName Schedule' tab.",
                    targetShapeBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    targetBorderRadius: BorderRadius.circular(20),
                    onNext: () {
                      ShowcaseView.get().next();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: SizedBox(
                        height: 34,
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: showcaseState.isShowcaseRunning
                                    ? null
                                    : () {
                                        ref
                                            .read(scheduleProvider.notifier)
                                            .switchTab(0);
                                        _clearInputs();
                                      },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  margin: const EdgeInsets.only(right: 10),
                                  decoration: BoxDecoration(
                                    gradient: scheduleState.selectedTab == 0
                                        ? _res.themes.buttonGradient
                                        : null,
                                    color: scheduleState.selectedTab == 0
                                        ? null
                                        : _res.themes.greyLight,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Your Reminders',
                                        style: AppTextStyle().commonTextStyle(
                                          textColor: _res.themes.blackPure,
                                          fontSize: 12,
                                          height: 0,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: showcaseState.isShowcaseRunning
                                    ? null
                                    : () {
                                        ref
                                            .read(scheduleProvider.notifier)
                                            .switchTab(1);
                                        _clearInputs();
                                      },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: scheduleState.selectedTab == 1
                                        ? _res.themes.buttonGradient
                                        : null,
                                    color: scheduleState.selectedTab == 1
                                        ? null
                                        : _res.themes.greyLight,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        "$_petName Schedule",
                                        style: AppTextStyle().commonTextStyle(
                                          textColor: _res.themes.blackPure,
                                          fontSize: 12,
                                          height: 0,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (reminders.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Text(
                          scheduleState.selectedTab == 1
                              ? "No schedule yet"
                              : "No reminders yet",
                          style: AppTextStyle().commonTextStyle(
                            textColor: _res.themes.black120,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  else
                    ...reminders.asMap().entries.map((entry) {
                      final reminder = entry.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Slidable(
                          key: ValueKey(reminder.id),
                          endActionPane: ActionPane(
                            motion: const ScrollMotion(),
                            extentRatio: 0.35,
                            children: [
                              const SizedBox(width: 15),
                              Builder(
                                builder: (innerContext) => Align(
                                  alignment: Alignment.center,
                                  child: Container(
                                    height: 35,
                                    width: 35,
                                    decoration: const BoxDecoration(
                                      color: Color(0x80B15600),
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      hoverColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      splashColor: Colors.transparent,
                                      onPressed: () async {
                                        await _showUpdateDialog(reminder).then((
                                          _,
                                        ) {
                                          Slidable.of(innerContext)?.close();
                                        });
                                      },
                                      icon: const Icon(Icons.edit, size: 18),
                                      color: Colors.white,
                                      padding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Builder(
                                builder: (innerContext) => Align(
                                  alignment: Alignment.center,
                                  child: Container(
                                    height: 35,
                                    width: 35,
                                    decoration: const BoxDecoration(
                                      color: Color(0x80B15600),
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      hoverColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      splashColor: Colors.transparent,
                                      onPressed: () async {
                                        await _showDeleteDialog(reminder).then((
                                          _,
                                        ) {
                                          Slidable.of(innerContext)?.close();
                                        });
                                      },
                                      icon: const Icon(Icons.delete, size: 18),
                                      color: Colors.white,
                                      padding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: _res.themes.greyLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        reminder.title,
                                        style: AppTextStyle().commonTextStyle(
                                          textColor: _res.themes.blackPure,
                                          fontSize: 15,
                                        ),
                                      ),
                                      if (reminder.reminderDate != null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4,
                                          ),
                                          child: Text(
                                            DateFormat('MMM dd, yyyy').format(
                                              DateTime.parse(
                                                reminder.reminderDate!,
                                              ),
                                            ),
                                            style: AppTextStyle()
                                                .commonTextStyle(
                                                  textColor:
                                                      _res.themes.black120,
                                                  fontSize: 12,
                                                ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: _res.themes.buttonGradient,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Builder(
                                    builder: (context) {
                                      final dateTime = DateFormat(
                                        "HH:mm:ss",
                                      ).parse(reminder.time);
                                      return Text(
                                        DateFormat("h:mm a").format(dateTime),
                                        style: AppTextStyle().commonTextStyle(
                                          appFontStyle: AppFontStyle.bold,
                                          fontSize: 16,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                  // Add New Reminder Section with Showcase
                  AppShowcase.commonShowcase(
                    context: context,
                    ref: ref,
                    showcaseKey: _addReminderKey,
                    title: scheduleState.selectedTab == 0
                        ? 'Add Your Reminder'
                        : 'Add Schedule',
                    description: scheduleState.selectedTab == 0
                        ? 'Enter a reminder name, select a date and time.'
                        : 'Choose a schedule type and time for $_petName. We\'ve selected "Wake Up Time" at 8:00 AM.',
                    targetShapeBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    targetBorderRadius: BorderRadius.circular(8),
                    onNext: () {
                      ShowcaseView.get().next();
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _res.themes.paleGrey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          if (scheduleState.selectedTab == 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TextField(
                                controller: _addNameController,
                                textAlign: TextAlign.center,
                                keyboardType: TextInputType.text,
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: 'Add New',
                                  counterText: '',
                                  hintStyle: AppTextStyle().commonTextStyle(
                                    textColor: _res.themes.black120,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: _res.themes.grey200,
                                    ),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: _res.themes.darkGolden,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          Row(
                            children: [
                              if (scheduleState.selectedTab == 1)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: AbsorbPointer(
                                      absorbing: isShowcaseRunning,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                          border: Border.all(
                                            color: _res.themes.grey200,
                                          ),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            hint: Text(
                                              _addNameController.text.isNotEmpty
                                                  ? _addNameController.text
                                                  : 'Select Type',
                                              style: AppTextStyle()
                                                  .commonTextStyle(
                                                    textColor:
                                                        _addNameController
                                                            .text
                                                            .isNotEmpty
                                                        ? _res.themes.blackPure
                                                        : _res.themes.black120,
                                                    fontSize: 14,
                                                  ),
                                            ),
                                            padding: EdgeInsets.zero,
                                            isExpanded: true,
                                            icon: Icon(
                                              Icons.arrow_drop_down,
                                              color: _res.themes.blackPure,
                                            ),
                                            items: _petScheduleOptions.map((
                                              String value,
                                            ) {
                                              return DropdownMenuItem<String>(
                                                value: value,
                                                child: Text(
                                                  value,
                                                  style: AppTextStyle()
                                                      .commonTextStyle(
                                                        textColor: _res
                                                            .themes
                                                            .blackPure,
                                                        fontSize: 14,
                                                      ),
                                                ),
                                              );
                                            }).toList(),
                                            onChanged: (String? newValue) {
                                              setState(() {
                                                _addNameController.text =
                                                    newValue ?? "";
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              if (scheduleState.selectedTab == 0)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: GestureDetector(
                                      onTap: isShowcaseRunning
                                          ? null
                                          : _showDatePicker,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                          border: Border.all(
                                            color: _res.themes.grey200,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.calendar_today,
                                              size: 18,
                                              color: _selectedDate == null
                                                  ? _res.themes.black120
                                                  : _res.themes.blackPure,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              _selectedDate == null
                                                  ? 'Date'
                                                  : DateFormat(
                                                      'MMM dd',
                                                    ).format(_selectedDate!),
                                              style: AppTextStyle()
                                                  .commonTextStyle(
                                                    fontSize: 13,
                                                    appFontStyle:
                                                        AppFontStyle.medium,
                                                    textColor:
                                                        _selectedDate == null
                                                        ? _res.themes.black120
                                                        : _res.themes.blackPure,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              scheduleState.selectedTab == 0
                                  ? Expanded(
                                      child: GestureDetector(
                                        onTap: isShowcaseRunning
                                            ? null
                                            : _showTimePicker,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                            border: Border.all(
                                              color: _res.themes.grey200,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.access_time,
                                                size: 18,
                                                color: _selectedTime == null
                                                    ? _res.themes.black120
                                                    : _res.themes.blackPure,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                _selectedTime == null
                                                    ? 'Time'
                                                    : _selectedTime!.format(
                                                        context,
                                                      ),
                                                style: AppTextStyle()
                                                    .commonTextStyle(
                                                      fontSize: 13,
                                                      appFontStyle:
                                                          AppFontStyle.medium,
                                                      textColor:
                                                          _selectedTime == null
                                                          ? _res.themes.black120
                                                          : _res
                                                                .themes
                                                                .blackPure,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                  : AppShowcase.commonShowcase(
                                      context: context,
                                      ref: ref,
                                      showcaseKey: _timePickerKey,
                                      title: 'Select Time',
                                      description:
                                          'Tap here to pick the time for your reminder. We\'ve set it to 8:00 AM.',
                                      targetShapeBorder: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      targetBorderRadius: BorderRadius.circular(
                                        5,
                                      ),
                                      onNext: () {
                                        ShowcaseView.get().next();
                                      },
                                      child: GestureDetector(
                                        onTap: isShowcaseRunning
                                            ? null
                                            : () => _showTimePicker(),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                            border: Border.all(
                                              color: _res.themes.grey200,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.access_time,
                                                size: 18,
                                                color: _selectedTime == null
                                                    ? _res.themes.black120
                                                    : _res.themes.blackPure,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                _selectedTime == null
                                                    ? 'Time'
                                                    : _selectedTime!.format(
                                                        context,
                                                      ),
                                                style: AppTextStyle()
                                                    .commonTextStyle(
                                                      fontSize: 13,
                                                      appFontStyle:
                                                          AppFontStyle.medium,
                                                      textColor:
                                                          _selectedTime == null
                                                          ? _res.themes.black120
                                                          : _res
                                                                .themes
                                                                .blackPure,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                              const SizedBox(width: 10),
                              AppShowcase.commonShowcase(
                                context: context,
                                ref: ref,
                                showcaseKey: _addButtonKey,
                                title: 'Add Reminder',
                                description: scheduleState.selectedTab == 0
                                    ? 'Tap here to save your reminder!'
                                    : 'Tap here to save the schedule! This will add "Wake Up Time" for $_petName at 8:00 AM.',
                                targetShapeBorder: const CircleBorder(),
                                targetBorderRadius: BorderRadius.circular(50),
                                disableBarrierInteraction: true,
                                child: GestureDetector(
                                  onTap: () async {
                                    final showcaseState = ref.read(
                                      showcaseFlowProvider,
                                    );
                                    if (showcaseState.isShowcaseRunning) {
                                      try {
                                        ShowcaseView.get().dismiss();
                                      } catch (e) {
                                        log('Error dismissing showcase: $e');
                                      }
                                    }
                                    await _addNewReminder();
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: _res.themes.greySecondary,
                                      shape: BoxShape.circle,
                                    ),
                                    padding: const EdgeInsets.all(1.5),
                                    child: Icon(
                                      Icons.add,
                                      color: _res.themes.blackPure,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showUpdateDialog(ReminderModel reminder) async {
    final notifier = ref.read(scheduleProvider.notifier);
    final scheduleState = ref.read(scheduleProvider);

    String raw = reminder.time.split('T').last.split('+').first;
    List<String> parts = raw.split(':');
    int hour24 = int.tryParse(parts[0]) ?? 0;
    int minute = int.tryParse(parts[1]) ?? 0;

    TimeOfDay selectedTime = TimeOfDay(hour: hour24, minute: minute);
    DateTime? selectedDate;

    if (reminder.reminderDate != null) {
      selectedDate = DateTime.parse(reminder.reminderDate!);
    }

    final titleController = TextEditingController(text: reminder.title);
    final formKey = GlobalKey<FormState>();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            decoration: BoxDecoration(
              color: _res.themes.paleGrey,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Update Reminder",
                        style: AppTextStyle().commonTextStyle(
                          fontSize: 18,
                          appFontStyle: AppFontStyle.bold,
                          textColor: _res.themes.blackPure,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.05),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 18,
                            color: Color(0xFF666666),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Conditional input based on selected tab
                        scheduleState.selectedTab == 0
                            ? TextFormField(
                                controller: titleController,
                                decoration: InputDecoration(
                                  labelText: 'Reminder Name',
                                  counterText: '',
                                  labelStyle: AppTextStyle().commonTextStyle(
                                    textColor: _res.themes.black120,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: _res.themes.grey200,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: _res.themes.darkGolden,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderSide: const BorderSide(
                                      color: Colors.red,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  focusedErrorBorder: OutlineInputBorder(
                                    borderSide: const BorderSide(
                                      color: Colors.red,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: _res.themes.grey200,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value:
                                        _petScheduleOptions.contains(
                                          titleController.text,
                                        )
                                        ? titleController.text
                                        : null,
                                    hint: Text(
                                      'Select Type',
                                      style: AppTextStyle().commonTextStyle(
                                        textColor: _res.themes.black120,
                                        fontSize: 14,
                                      ),
                                    ),
                                    padding: EdgeInsets.zero,
                                    isExpanded: true,
                                    icon: Icon(
                                      Icons.arrow_drop_down,
                                      color: _res.themes.blackPure,
                                    ),
                                    items: _petScheduleOptions.map((
                                      String value,
                                    ) {
                                      return DropdownMenuItem<String>(
                                        value: value,
                                        child: Text(
                                          value,
                                          style: AppTextStyle().commonTextStyle(
                                            textColor: _res.themes.blackPure,
                                            fontSize: 14,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (String? newValue) {
                                      setDialogState(() {
                                        titleController.text = newValue ?? "";
                                      });
                                    },
                                  ),
                                ),
                              ),
                        const SizedBox(height: 16),
                        // Date picker for user reminders
                        if (scheduleState.selectedTab == 0)
                          GestureDetector(
                            onTap: () async {
                              final DateTime? pickedDate = await showDatePicker(
                                context: context,
                                initialDate: selectedDate ?? DateTime.now(),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                                builder: (context, child) {
                                  return Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: ColorScheme.light(
                                        primary: const Color(0xFFD7A86E),
                                        onPrimary: Colors.white,
                                        surface: _res.themes.paleGrey,
                                        onSurface: _res.themes.blackPure,
                                      ),
                                      dialogTheme: DialogThemeData(
                                        backgroundColor: _res.themes.paleGrey,
                                      ),
                                    ),
                                    child: child!,
                                  );
                                },
                              );

                              if (pickedDate != null) {
                                setDialogState(() {
                                  selectedDate = pickedDate;
                                });
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: _res.themes.grey200),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    size: 18,
                                    color: _res.themes.blackPure,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    selectedDate == null
                                        ? 'Select Date'
                                        : DateFormat(
                                            'MMM dd, yyyy',
                                          ).format(selectedDate!),
                                    style: AppTextStyle().commonTextStyle(
                                      fontSize: 13,
                                      appFontStyle: AppFontStyle.medium,
                                      textColor: _res.themes.blackPure,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (scheduleState.selectedTab == 0)
                          const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () async {
                            final TimeOfDay? pickedTime = await showTimePicker(
                              context: context,
                              initialTime: selectedTime,
                              builder: (context, child) {
                                return MediaQuery(
                                  data: MediaQuery.of(
                                    context,
                                  ).copyWith(alwaysUse24HourFormat: false),
                                  child: Theme(
                                    data: Theme.of(context).copyWith(
                                      timePickerTheme: TimePickerThemeData(
                                        backgroundColor: _res.themes.paleGrey,
                                        hourMinuteColor: _res.themes.greyLight,
                                        hourMinuteTextColor:
                                            _res.themes.blackPure,
                                        dayPeriodColor: const Color(0xFFD7A86E),
                                        dialHandColor: const Color(0xFFD7A86E),
                                        dialBackgroundColor:
                                            _res.themes.greyLight,
                                        dialTextColor: _res.themes.blackPure,
                                        entryModeIconColor: const Color(
                                          0xFFD7A86E,
                                        ),
                                      ),
                                      textButtonTheme: TextButtonThemeData(
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(
                                            0xFFD7A86E,
                                          ),
                                        ),
                                      ),
                                    ),
                                    child: child!,
                                  ),
                                );
                              },
                            );

                            if (pickedTime != null) {
                              setDialogState(() {
                                selectedTime = pickedTime;
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(color: _res.themes.grey200),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 18,
                                  color: _res.themes.blackPure,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  selectedTime.format(context),
                                  style: AppTextStyle().commonTextStyle(
                                    fontSize: 13,
                                    appFontStyle: AppFontStyle.medium,
                                    textColor: _res.themes.blackPure,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            height: 45,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFE5E5E5),
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                "Cancel",
                                style: AppTextStyle().commonTextStyle(
                                  textColor: _res.themes.blackPure,
                                  appFontStyle: AppFontStyle.medium,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (formKey.currentState!.validate()) {
                              // Validate future date for user reminders
                              if (scheduleState.selectedTab == 0) {
                                if (selectedDate == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Please select a date'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                final now = DateTime.now();
                                final selectedDateTime = DateTime(
                                  selectedDate!.year,
                                  selectedDate!.month,
                                  selectedDate!.day,
                                  selectedTime.hour,
                                  selectedTime.minute,
                                );

                                if (!selectedDateTime.isAfter(now)) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Please select a future date and time.',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }
                              }

                              int hour = selectedTime.hourOfPeriod;
                              if (hour == 0) hour = 12;
                              bool isAM = selectedTime.period == DayPeriod.am;

                              notifier.updateReminder(
                                reminder.id,
                                titleController.text,
                                hour.toString(),
                                selectedTime.minute.toString().padLeft(2, '0'),
                                isAM,
                                context,
                                reminderDate: selectedDate,
                              );

                              Navigator.pop(context);
                            }
                          },
                          child: Container(
                            height: 45,
                            decoration: BoxDecoration(
                              gradient: _res.themes.buttonGradient,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFFD7A86E,
                                  ).withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                "Update",
                                style: AppTextStyle().commonTextStyle(
                                  textColor: _res.themes.blackPure,
                                  appFontStyle: AppFontStyle.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(ReminderModel reminder) async {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _res.themes.paleGrey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Delete Reminder",
              style: AppTextStyle().commonTextStyle(
                fontSize: 18,
                appFontStyle: AppFontStyle.bold,
                textColor: _res.themes.blackPure,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 18,
                  color: Color(0xFF666666),
                ),
              ),
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        content: Text(
          "Are you sure you want to delete this reminder?",
          style: AppTextStyle().commonTextStyle(
            textColor: _res.themes.black120,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    height: 45,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFE5E5E5),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        "Cancel",
                        style: AppTextStyle().commonTextStyle(
                          textColor: _res.themes.blackPure,
                          appFontStyle: AppFontStyle.medium,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    ref
                        .read(scheduleProvider.notifier)
                        .deleteReminder(reminder.id, context);
                    Navigator.pop(context);
                  },
                  child: Container(
                    height: 45,
                    decoration: BoxDecoration(
                      gradient: _res.themes.buttonGradient,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD7A86E).withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        "Delete",
                        style: AppTextStyle().commonTextStyle(
                          textColor: _res.themes.blackPure,
                          appFontStyle: AppFontStyle.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
