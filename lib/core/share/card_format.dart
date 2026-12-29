/// The shapes a shared picture card comes in, in logical pixels; saved at three times this.
enum CardFormat {
  post(360, 450),
  story(360, 640);

  const CardFormat(this.width, this.height);

  final double width;
  final double height;
}
