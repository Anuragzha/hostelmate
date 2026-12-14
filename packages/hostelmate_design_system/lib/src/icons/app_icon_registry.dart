import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../tokens/app_colors.dart';

/// Typed registry of all custom SVG icons generated for HostelMate.
enum HmIcon {
  home('home'),
  homeActive('home_active'),
  services('services'),
  servicesActive('services_active'),
  inbox('inbox'),
  inboxActive('inbox_active'),
  profile('profile'),
  profileActive('profile_active'),
  mail('mail'),
  lock('lock'),
  eye('eye'),
  eyeOff('eye_off'),
  qrCode('qr_code'),
  signOut('sign_out'),
  leave('leave'),
  repair('repair'),
  mess('mess'),
  laundry('laundry'),
  bed('bed'),
  fees('fees'),
  visitor('visitor'),
  digitalId('digital_id'),
  notice('notice'),
  support('support'),
  marketplace('marketplace'),
  lostFound('lost_found'),
  expenses('expenses'),
  posts('posts'),
  users('users'),
  polls('polls'),
  splitArrows('split_arrows'),
  plumbing('plumbing'),
  electrical('electrical'),
  ac('ac'),
  fan('fan'),
  furniture('furniture'),
  moreDots('more_dots'),
  kitchenHat('kitchen_hat'),
  stock('stock'),
  waste('waste'),
  grain('grain'),
  dairy('dairy'),
  produce('produce'),
  oil('oil'),
  building('building'),
  shield('shield'),
  settings('settings'),
  bell('bell'),
  phone('phone'),
  calendar('calendar'),
  clock('clock'),
  location('location'),
  camera('camera'),
  plus('plus'),
  search('search'),
  filter('filter'),
  trash('trash'),
  edit('edit'),
  checkCircle('check_circle'),
  alertTriangle('alert_triangle'),
  alertCircle('alert_circle'),
  infoCircle('info_circle'),
  emergencySiren('emergency_siren'),
  arrowLeft('arrow_left'),
  arrowRight('arrow_right'),
  chevronRight('chevron_right'),
  chevronDown('chevron_down'),
  download('download'),
  send('send'),
  play('play'),
  star('star'),
  starFilled('star_filled'),
  heart('heart'),
  heartFilled('heart_filled'),
  document('document'),
  history('history'),
  close('close'),
  check('check');

  const HmIcon(this.fileName);
  final String fileName;

  String get assetPath =>
      'packages/hostelmate_design_system/assets/icons/$fileName.svg';
}

class HmSvgIcon extends StatelessWidget {
  const HmSvgIcon(
    this.icon, {
    super.key,
    this.size = 22,
    this.color = HmColors.primary,
    this.semanticLabel,
  });

  final HmIcon icon;
  final double size;
  final Color color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      icon.assetPath,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
    );
  }
}

abstract final class HmAssets {
  static const String pkg = 'packages/hostelmate_design_system/assets';
  static const String logoMark = '$pkg/logos/hostelmate_mark.svg';
  static const String logoMarkInverse =
      '$pkg/logos/hostelmate_mark_inverse.svg';
  static const String campusWelcome = '$pkg/illustrations/campus_welcome.jpg';
  static const String hostelLineArt = '$pkg/illustrations/hostel_line_art.svg';
  static const String communityLineArt =
      '$pkg/illustrations/community_line_art.svg';
  static const String laundryLineArt =
      '$pkg/illustrations/laundry_line_art.svg';
  static const String expensesLineArt =
      '$pkg/illustrations/expenses_line_art.svg';
  static const String visitorBadge = '$pkg/illustrations/visitor_badge.svg';
  static const String emptyList = '$pkg/illustrations/empty_list.svg';
  static const String emptyInbox = '$pkg/illustrations/empty_inbox.svg';
  static const String emptyMeal = '$pkg/illustrations/empty_meal.svg';
  static const String emptyRepair = '$pkg/illustrations/empty_repair.svg';
  static const String avatarSilhouette =
      '$pkg/illustrations/avatar_silhouette.svg';
}
