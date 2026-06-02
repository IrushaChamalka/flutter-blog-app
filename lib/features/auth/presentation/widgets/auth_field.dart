import 'package:flutter/material.dart';

class AuthField extends StatelessWidget {
  final String labelText;
  final TextEditingController? controller;
  final bool isPassword;
  const AuthField({super.key, required this.labelText, this.controller,this.isPassword = false});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      decoration: InputDecoration(labelText: labelText),
      controller: controller,
      obscureText: isPassword,
      validator: (value) {
        if ( value!.isEmpty) {
          return 'Please enter $labelText';
        }
        return null;
      },
    );
  }
}
