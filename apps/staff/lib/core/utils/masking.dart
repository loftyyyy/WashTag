/// Masks a Philippine mobile number for the public tracking document.
///
/// 09171234521 -> 09XX-XXX-**21
String maskPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 6) return '***';
  var local = digits;
  if (local.startsWith('63') && local.length == 12) {
    local = '0${local.substring(2)}';
  }
  if (local.length > 11) local = local.substring(local.length - 11);
  if (local.length == 11) {
    return '${local.substring(0, 2)}XX-XXX-**${local.substring(9)}';
  }
  final prefix = local.substring(0, 2);
  final suffix = local.substring(local.length - 2);
  final masked = 'X' * (local.length - 4);
  return '$prefix$masked-$suffix';
}
