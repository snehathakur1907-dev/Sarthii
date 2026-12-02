import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../models/signed_in_account.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../services/alert_service.dart';
import '../../../services/call_service.dart';
import '../../../services/connected_accounts.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/credential_validator.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

enum _CallState { ready, opened, failed, practiced }

/// Calling a linked person (3H.2; replaces Figma's demo H03 `1:1309` and
/// C11 `1:2332`). The number comes from the link store, checked for an
/// active link each time; it is never invented. "Open phone app" hands the
/// number to Android's dialler, where the person presses call. Afterwards
/// it says only that the phone app opened — not that anyone answered
/// (H04/H05 are not shown). During a practice trip nothing opens.
class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.role,
    required this.otherId,
    this.alertId,
  });

  final UserRole role;
  final String otherId;
  final String? alertId;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Future<(ConnectedAccount?, ContactResult)>? _contact;
  var _state = _CallState.ready;
  var _opening = false;

  // The router reuses this screen when only the id in the link changes.
  @override
  void didUpdateWidget(covariant CallScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.otherId != widget.otherId ||
        oldWidget.alertId != widget.alertId) {
      _contact = _load()..ignore();
      _state = _CallState.ready;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _contact ??= _load();
  }

  Future<(ConnectedAccount?, ContactResult)> _load() async {
    final account = context.read<SessionState>().account;
    final links = context.read<AccountLinkService>();
    if (account == null) return (null, const ContactNotLinked());
    final other = await findConnectedAccount(links, account, widget.otherId);
    final contact = await _contactFor(account, links);
    return (other, contact);
  }

  Future<ContactResult> _contactFor(
    SignedInAccount account,
    AccountLinkService links,
  ) {
    final alertId = widget.alertId;
    if (widget.role == UserRole.caretaker && alertId != null) {
      return context.read<AlertService>().contactForAlert(alertId: alertId);
    }
    return links.contactFor(account: account, otherId: widget.otherId);
  }

  Future<void> _open() async {
    if (_opening) return;
    final account = context.read<SessionState>().account;
    final links = context.read<AccountLinkService>();
    final calls = context.read<CallService>();
    if (account == null) return;
    setState(() => _opening = true);
    // Check the link again right before using the number.
    final contact = await _contactFor(account, links);
    if (!mounted) return;
    if (contact is! ContactNumber) {
      final reloaded = _load()..ignore();
      setState(() {
        _opening = false;
        _contact = reloaded;
      });
      return;
    }
    final result = await calls.openDialer(contact.phoneNumber);
    if (!mounted) return;
    setState(() {
      _opening = false;
      _state = result == CallLaunchResult.dialerOpened
          ? _CallState.opened
          : _CallState.failed;
    });
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.home(widget.role));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final journey = context.watch<JourneyState>();
    final practice =
        widget.role == UserRole.traveller &&
        journey.inProgress &&
        journey.plan!.isPractice;
    final back = SarthiButton(
      key: const Key('call-back'),
      label: journey.inProgress && widget.role == UserRole.traveller
          ? l10n.backToStepAction
          : l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: _back,
    );

    return FutureBuilder<(ConnectedAccount?, ContactResult)>(
      future: _contact,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.callCaretakerChoose,
            content: Text(l10n.loadingMessage, style: AppTypography.body),
            actions: [back],
          );
        }
        final (other, contact) =
            snapshot.data ?? (null, const ContactNotLinked());
        if (other == null || contact is ContactNotLinked) {
          return SarthiScreenLayout(
            title: l10n.callCaretakerChoose,
            content: Text(
              l10n.accountNoLongerLinked,
              key: const Key('call-not-linked'),
              style: AppTypography.body,
            ),
            actions: [back],
          );
        }
        final name = other.name.trim().isEmpty
            ? (widget.role == UserRole.traveller
                  ? l10n.roleCaretakerLabel
                  : l10n.roleTravellerLabel)
            : other.name.trim();
        final number = contact is ContactNumber ? contact.phoneNumber : null;

        final String message;
        if (practice) {
          message = _state == _CallState.practiced
              ? l10n.practiceCallDone
              : l10n.practiceCallNote;
        } else if (contact is ContactUnavailable) {
          message = l10n.callContactUnavailable;
        } else if (number == null) {
          message = l10n.callNoNumber(name);
        } else {
          message = switch (_state) {
            _CallState.opened =>
              widget.role == UserRole.traveller
                  ? l10n.callOpened
                  : l10n.callOpenedCaretaker,
            _CallState.failed => l10n.callFailed,
            _ => l10n.callExplain(name),
          };
        }

        return SarthiScreenLayout(
          title: l10n.callTravellerAction(name),
          listenText: '${l10n.callTravellerAction(name)}. $message',
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (practice) ...[
                InlineNotice(
                  key: const Key('practice-banner'),
                  message: l10n.practiceBanner,
                ),
                const SizedBox(height: AppSpacing.medium),
              ],
              const IllustrationPanel(
                artwork: AppArtwork.phone,
                decorative: true,
              ),
              const SizedBox(height: AppSpacing.section),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  key: const Key('call-message'),
                  style: AppTypography.body,
                ),
              ),
              if (number != null && !practice) ...[
                const SizedBox(height: AppSpacing.small),
                Text(
                  l10n.callNumber(
                    CredentialValidator.displayIdentifier(number),
                  ),
                  key: const Key('call-number'),
                  style: AppTypography.fieldValue,
                ),
              ],
              if (widget.role == UserRole.traveller) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('emergency-note'),
                  message: l10n.emergencyNote,
                ),
              ],
            ],
          ),
          actions: [
            if (practice && _state != _CallState.practiced)
              SarthiButton(
                key: const Key('practice-call'),
                label: l10n.practiceCallAction,
                icon: Icons.phone_outlined,
                onPressed: () => setState(() => _state = _CallState.practiced),
              )
            else if (!practice && number != null)
              SarthiButton(
                key: const Key('open-phone-app'),
                label: l10n.openPhoneAppAction,
                icon: Icons.phone_outlined,
                onPressed: _opening ? null : _open,
              ),
            if (widget.role == UserRole.traveller &&
                !practice &&
                (number == null || _state != _CallState.ready))
              SarthiButton(
                key: const Key('call-send-help'),
                label: l10n.sendHelpAction,
                icon: Icons.support_agent,
                variant: SarthiButtonVariant.secondary,
                onPressed: () => context.push(
                  AppRoutePaths.travellerAssist(AssistKind.needHelp),
                ),
              ),
            back,
          ],
        );
      },
    );
  }
}
