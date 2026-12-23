import 'package:folio/theme/glass.dart';
import 'package:flutter/material.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/helpers/contact_form.dart';
import 'package:folio/helpers/school_admin.dart';
import 'package:folio/models/user.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_mobile_ui/common/tinta_confirm.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'profile_screen.i18n.dart';

/// "Ügyintézés" blocks on the profile's data tab: school supplies package,
/// driving licence course approval (parents) and school device (parents).
/// Each block only shows up when KRÉTA has something for it.
class ProfileSchoolAdmin extends StatefulWidget {
  const ProfileSchoolAdmin({super.key});

  @override
  State<ProfileSchoolAdmin> createState() => _ProfileSchoolAdminState();
}

class _ProfileSchoolAdminState extends State<ProfileSchoolAdmin> {
  StudyKit? _kit;
  LicenseApplication? _license;
  bool _deviceEnabled = false;
  DateTime? _deviceRegistered;
  bool _approving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<dynamic> _get(KretaClient k, String url) async {
    try {
      return await k.getAPI(url, optional: true);
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    final user = Provider.of<UserProvider>(context, listen: false);
    final kreta = Provider.of<KretaClient>(context, listen: false);
    final iss = user.instituteCode;
    if (iss == null) return;
    final parent = user.user?.role == Role.parent;

    final kit = StudyKit.fromJson(await _get(kreta, KretaAPI.studyKit(iss)));
    LicenseApplication? license;
    bool deviceEnabled = false;
    DateTime? deviceAt;
    if (parent) {
      final active = await _get(kreta, KretaAPI.licenseModuleActive(iss));
      final available = active == true
          ? await _get(kreta, KretaAPI.licenseAvailable(iss))
          : false;
      if (available == true) {
        license = LicenseApplication.fromJson(
            await _get(kreta, KretaAPI.licenseApplication(iss)));
      }
      deviceEnabled =
          await _get(kreta, KretaAPI.deviceRegistrationEnabled(iss)) == true;
      if (deviceEnabled) {
        deviceAt = deviceRegisteredAt(
            await _get(kreta, KretaAPI.deviceRegistration(iss)));
      }
    }
    if (!mounted) return;
    setState(() {
      _kit = kit;
      _license = license;
      _deviceEnabled = deviceEnabled;
      _deviceRegistered = deviceAt;
    });
  }

  String _day(DateTime d) => DateFormat("yyyy. MM. dd.").format(d);

  Future<void> _approveLicense() async {
    final l = _license;
    if (l == null) return;
    final ok = await showTintaConfirm(
      context,
      title: "license_approve_title".i18n,
      message: "license_approve_body".i18n.fill([l.studentName]),
      confirmLabel: "license_approve".i18n,
      cancelLabel: "cancel".i18n,
      fallback: (c) => AlertDialog(
        title: Text("license_approve_title".i18n),
        content: Text("license_approve_body".i18n.fill([l.studentName])),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(c).pop(false),
              child: Text("cancel".i18n)),
          TextButton(
              onPressed: () => Navigator.of(c).pop(true),
              child: Text("license_approve".i18n)),
        ],
      ),
    );
    if (!ok || !mounted) return;
    final iss = Provider.of<UserProvider>(context, listen: false).instituteCode;
    if (iss == null) return;
    setState(() => _approving = true);
    final res = await Provider.of<KretaClient>(context, listen: false)
        .postAPI(KretaAPI.licenseApprove(iss), rawResponse: true);
    final dynamic r = res;
    final problem =
        contactSaveProblem(r?.statusCode as int?, r?.body as String?);
    if (!mounted) return;
    setState(() => _approving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(problem == null
            ? "license_approved_snack".i18n
            : "license_approve_failed".i18n)));
    if (problem == null) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[];
    final kit = _kit;
    if (kit != null) {
      blocks.add(_header(context, "study_kit".i18n));
      blocks.add(_card(context, [
        _row(context, Icons.backpack_rounded, "study_kit_requested".i18n,
            kit.requested ? "yes".i18n : "no".i18n),
        if (kit.handOutFrom != null || kit.handOutTo != null)
          _row(
              context,
              Icons.event_rounded,
              "study_kit_handout".i18n,
              [kit.handOutFrom, kit.handOutTo]
                  .whereType<DateTime>()
                  .map(_day)
                  .join(" – ")),
        if (kit.requested)
          _row(
              context,
              Icons.check_circle_rounded,
              "study_kit_picked_up".i18n,
              kit.pickedUp != null
                  ? _day(kit.pickedUp!)
                  : "study_kit_not_yet".i18n),
      ]));
    }
    final license = _license;
    if (license != null) {
      blocks.add(_header(context, "license_course".i18n));
      blocks.add(_card(context, [
        _row(context, Icons.directions_car_rounded, "license_applicant".i18n,
            license.studentName.isEmpty ? "—" : license.studentName),
        if (license.approved)
          _row(
              context,
              Icons.verified_rounded,
              "license_status".i18n,
              license.approvedAt != null
                  ? "license_approved_on".i18n.fill([_day(license.approvedAt!)])
                  : "license_approved".i18n)
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(14.0, 4.0, 14.0, 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("license_waiting".i18n,
                    style: TextStyle(
                        fontSize: 13.0,
                        color:
                            AppColors.of(context).text.withValues(alpha: .65))),
                const SizedBox(height: 8.0),
                FilledButton(
                  onPressed: _approving ? null : _approveLicense,
                  child: Text("license_approve".i18n),
                ),
              ],
            ),
          ),
      ]));
    }
    if (_deviceEnabled) {
      blocks.add(_header(context, "school_device".i18n));
      blocks.add(_card(context, [
        if (_deviceRegistered != null)
          _row(
              context,
              Icons.laptop_rounded,
              "school_device_registered".i18n,
              _deviceRegistered!.year > 1 ? _day(_deviceRegistered!) : "yes".i18n)
        else
          Padding(
            padding: const EdgeInsets.all(14.0),
            child: Text("school_device_how".i18n,
                style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.of(context).text.withValues(alpha: .75))),
          ),
      ]));
    }
    if (blocks.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [...blocks, const SizedBox(height: 4.0)],
    );
  }

  Widget _header(BuildContext context, String label) => Padding(
        padding: const EdgeInsets.only(top: 14.0, bottom: 6.0, left: 28.0),
        child: Row(children: [
          Container(
            width: 3.5,
            height: 18.0,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(2.0),
            ),
          ),
          const SizedBox(width: 10.0),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
            ),
          ),
        ]),
      );

  Widget _card(BuildContext context, List<Widget> children) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border.fromBorderSide(glassHairline(context)),
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16.0),
          ),
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children),
        ),
      );

  Widget _row(BuildContext context, IconData icon, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
        child: Row(children: [
          Icon(icon,
              size: 22.0,
              color: AppColors.of(context).text.withValues(alpha: 0.65)),
          const SizedBox(width: 14.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color:
                            AppColors.of(context).text.withValues(alpha: 0.5))),
                Text(value,
                    style: TextStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w600,
                        color: AppColors.of(context).text)),
              ],
            ),
          ),
        ]),
      );
}
