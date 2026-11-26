import 'package:material_ui/material_ui.dart';


class BuildNavigator {
  static void build({
    required Widget link,
    required BuildContext context,
  }) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => link)
    );
  }
}