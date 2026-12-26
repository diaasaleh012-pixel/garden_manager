String bagNo(int id) => id.toString().padLeft(3, '0');
String day(DateTime d) => d.toIso8601String().substring(0, 10);
const statuses = ['لم تتم الزراعة', 'تمت الزراعة', 'بانتظار الإنبات', 'أنبت',
  'في مرحلة النمو', 'جاهز للنقل', 'مثمر', 'تم الحصاد', 'مات النبات'];
