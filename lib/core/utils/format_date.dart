const _monthsByMMM = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatDateBydMMMYYYY(DateTime dateTime) {
  return '${dateTime.day} ${_monthsByMMM[dateTime.month - 1]}, ${dateTime.year}';
}