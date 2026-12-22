import 'package:flutter/material.dart';

/// App bar of the three tabs: large title on the left (ui-spec §2, T80).
AppBar tabAppBar(String title, {List<Widget>? actions}) => AppBar(
  centerTitle: false,
  title: Text(
    title,
    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
  ),
  actions: actions,
);
