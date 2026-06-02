import 'package:flutter/material.dart';

class BlogEditor extends StatelessWidget {

final TextEditingController controller;
final String textHint;

  const BlogEditor({super.key, required this.controller,required this.textHint});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: null,
      validator:(value){
        if(value!.isEmpty){
          return 'This field cannot be empty';
        }
        return null;

      },
      decoration: InputDecoration(
        hintText: textHint,
      ),
    );
  }
}