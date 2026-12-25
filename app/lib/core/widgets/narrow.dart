import 'package:flutter/widgets.dart';

const _phoneWidth = 600.0;

bool isNarrow(BuildContext context) =>
    MediaQuery.sizeOf(context).width < _phoneWidth;
