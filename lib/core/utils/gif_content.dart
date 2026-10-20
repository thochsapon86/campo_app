/// คืน URL สำหรับแสดง GIF จาก GIPHY หรือ null ถ้า content เป็นข้อความทั่วไป
/// ใช้รูปแบบเดียวกันทั้งคอมเมนต์และแชท โดยไม่ต้องเพิ่มคอลัมน์ในฐานข้อมูล
String? gifUrlFromContent(String content) {
  final uri = Uri.tryParse(content);
  if (uri == null ||
      uri.scheme != 'https' ||
      !uri.host.endsWith('.giphy.com') ||
      !uri.path.toLowerCase().endsWith('.gif')) {
    return null;
  }
  return content;
}
