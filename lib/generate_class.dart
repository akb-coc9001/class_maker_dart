import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class GeneratePage extends StatefulWidget {
  const GeneratePage({super.key});

  @override
  State<GeneratePage> createState() => _GeneratePageState();
}

class _GeneratePageState extends State<GeneratePage> {
  final TextEditingController _classNameController = TextEditingController(
    // text: 'EmptyModel',
  );
  final TextEditingController _dataTypeController = TextEditingController(
    text: 'String',
  );
  final TextEditingController _fieldNameController = TextEditingController(
    // text: 'fieldName',
  );
  final TextEditingController _jsonController = TextEditingController();
  bool isRequired = false;

  String _generatedClass = '';
  String _errorJson = '';

  final _dataTypes = [
    'String',
    'int',
    'double',
    'bool',
    // 'List',
    // 'Map',
    'dateTime',
    'Timestamp',
  ];

  final _fields = <FieldModel>[];

  void _fieldsToJson() {
    final _buffer = StringBuffer();

    for (var field in _fields) {
      var _map = {
        "dataType": field.dataType,
        "fieldName": field.fieldName,
        'isRequired': field.isRequired,
      };
      _buffer.write('${jsonEncode(_map)},');
    }
    var result = _buffer.toString();
    if (result.endsWith(',')) {
      result = result.substring(0, result.trimRight().length - 1);
    }
    _jsonController.text = '[$result]';
  }

  void _makeFieldsFromJson() {
    final jsonSet = jsonDecode(_jsonController.text);

    _fields.clear();
    for (var _json in jsonSet) {
      setState(() {
        _fields.add(
          // FieldModel(dataType: dataType, fieldName: key, isRequired: false),
          FieldModel(
            dataType: _json['dataType'],
            fieldName: _json['fieldName'],
            isRequired: _json['isRequired'],
          ),
        );
      });
    }
    return;
    // for (var _json in jsonSet) {
    //   var _obj = jsonDecode(_json);
    //   // print(_obj);
    //   if (_obj is Map<String, dynamic>) {
    //     // print(_obj);
    //     _obj.forEach((key, value) {
    //       String dataType;
    //       if (value is String) {
    //         dataType = 'String';
    //       } else if (value is int) {
    //         dataType = 'int';
    //       } else if (value is double) {
    //         dataType = 'double';
    //       } else if (value is bool) {
    //         dataType = 'bool';
    //       } else if (value is List) {
    //         dataType = 'List';
    //         // } else if (value is Map) {
    //         // dataType = 'Map';
    //       } else {
    //         dataType = 'dynamic';
    //       }

    //       setState(() {
    //         _fields.add(
    //           FieldModel(dataType: dataType, fieldName: key, isRequired: false),
    //           // FieldModel(dataType: json['dataType'], fieldName: json['fieldName'], isRequired: json['isRequired']),
    //         );
    //       });
    //     });
    //   }
    // }
  }

  void _generateClass() {
    final className = _classNameController.text.trim();

    final buffer = StringBuffer();
    // class declaration
    buffer.writeln('class $className {');
    // fields
    buffer.write('  \n// fields\n');
    for (var _field in _fields) {
      buffer.write('  final ${_field.dataType}');
      _field.isRequired ? buffer.write(" ") : buffer.write("? ");
      buffer.write('${_field.fieldName};\n');
    }
    // contructor
    buffer.write('\n\n // contructor\n  $className({\n');

    for (var _field in _fields) {
      buffer.write(isRequired ? '    Required' : "    ");
      buffer.write(" this.${_field.fieldName}=");
      var _default = switch (_field.dataType) {
        'String' => "''",
        'int' => '0',
        'double' => '0.0',
        'bool' => 'false',
        // 'List' => 'const []',
        // 'Map' => 'const {}',
        'dateTime' => 'DateTime.now()',
        'Timestamp' => 'Timestamp.now()',
        _ => 'null',
      };
      buffer.write('$_default,\n');
    }

    buffer.writeln('  });');

    // fromFireStore
    buffer.write('\n  $className fromFireStore(DocumentSnapshot snapshot) {\n');
    buffer.writeln('    return $className(');
    buffer.writeln('      uid:snapshot.id,');
    for (var _field in _fields) {
      buffer.writeln(
        '      ${_field.fieldName}: snapshot["${_field.fieldName}"],',
      );
    }
    buffer.writeln('    );');
    buffer.writeln('  }');

    // toJson
    buffer.write('\n  Map<String, dynamic> toJson() {\n');
    buffer.writeln('    return {');
    for (var _field in _fields) {
      buffer.writeln("      '${_field.fieldName}': ${_field.fieldName},");
    }
    buffer.writeln('    };');
    buffer.writeln('  }');

    // toJsonWithUID
    buffer.write('\n  Map<String, dynamic> toJsonWithUID() {\n');
    buffer.writeln('    var _map = toJson();');
    buffer.writeln("    _map.addAll({'uid': uid});");
    buffer.writeln("    return _map;");
    buffer.writeln('  }');

    // fromJson
    buffer.write(
      '\n  static $className fromJson(Map<String, dynamic> json) {\n',
    );
    buffer.writeln('    return $className(');
    buffer.writeln('      // uid: json["uid"],');
    for (var _field in _fields) {
      buffer.writeln('      ${_field.fieldName}: json["${_field.fieldName}"],');
    }
    buffer.writeln('    );');
    buffer.writeln('  }');

    // copyWith
    buffer.write('\n  $className copyWith({\n');
    buffer.writeln('    String? uid,');
    for (var _field in _fields) {
      buffer.writeln('    ${_field.dataType}? ${_field.fieldName},');
    }
    buffer.writeln('  }) {');
    buffer.writeln('    return $className(');
    buffer.writeln('      uid: uid ?? this.uid,');
    for (var _field in _fields) {
      buffer.writeln(
        '      ${_field.fieldName}: ${_field.fieldName} ?? this.${_field.fieldName},',
      );
    }
    buffer.writeln('    );');
    buffer.writeln('  }');

    // toString
    buffer.write('\n  @override\n  String toString() {\n');
    buffer.writeln('    return \'$className(');
    for (var _field in _fields) {
      buffer.write(' ${_field.fieldName}: \$${_field.fieldName},');
    }
    buffer.writeln(' )\';');
    buffer.writeln('  }');

    // equality
    buffer.writeln('\n  @override');
    buffer.writeln('  bool operator ==(Object other) =>');
    buffer.writeln('      other is className &&');
    buffer.writeln('      runtimeType == other.runtimeType &&');
    buffer.writeln('      uid == other.uid &&');
    for (var _field in _fields) {
      if (_field != _fields.last) {
        buffer.writeln(
          '      ${_field.fieldName} == other.${_field.fieldName} &&',
        );
      } else {
        buffer.writeln(
          '      ${_field.fieldName} == other.${_field.fieldName};',
        );
      }
    }

    // hashCode
    buffer.writeln('\n  @override');
    buffer.writeln('  int get hashCode => Object.hash(');
    buffer.writeln('      uid,');
    for (var _field in _fields) {
      buffer.writeln('      ${_field.fieldName},');
    }
    buffer.writeln('  );');

    // final closing brace
    buffer.writeln('}');
    setState(() {
      _generatedClass = buffer.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class Model Generator'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Text('Github: '),
                  const SizedBox(width: 20),
                  InkWell(
                    child: const Text(
                      'https://github.com/akb-coc9001/class_maker_dart',
                      style: TextStyle(
                        color: Colors.blue,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    onTap: () async {
                      final url = Uri.parse(
                        'https://github.com/akb-coc9001/class_maker_dart',
                      );
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      } else {
                        throw 'Could not launch $url';
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _classNameController.clear();
                        _dataTypeController.clear();
                        _fieldNameController.clear();
                        isRequired = false;
                        _jsonController.clear();
                      });
                    },
                    child: const Text('New Class'),
                  ),

                  const SizedBox(width: 30),

                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _classNameController.text = 'UserModel';
                        _dataTypeController.clear();
                        _fieldNameController.clear();
                        isRequired = false;
                        _jsonController.clear();
                        _fields.clear();
                        _fields.addAll([
                          FieldModel(
                            dataType: 'String',
                            fieldName: 'id',
                            isRequired: true,
                          ),
                          FieldModel(
                            dataType: 'String',
                            fieldName: 'name',
                            isRequired: true,
                          ),
                          FieldModel(
                            dataType: 'int',
                            fieldName: 'age',
                            isRequired: false,
                          ),
                          FieldModel(
                            dataType: 'bool',
                            fieldName: 'isActive',
                            isRequired: false,
                          ),
                          FieldModel(
                            dataType: 'double',
                            fieldName: 'score',
                            isRequired: false,
                          ),
                          FieldModel(
                            dataType: 'dateTime',
                            fieldName: 'createdAt',
                            isRequired: true,
                          ),
                          FieldModel(
                            dataType: 'Timestamp',
                            fieldName: 'updatedAt',
                            isRequired: false,
                          ),
                        ]);

                        _fieldsToJson();
                        _generateClass();
                      });
                    },
                    child: const Text('Example Class'),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _classNameController,
                decoration: const InputDecoration(
                  labelText: 'Class Name',
                  hintText: "Enter your class name",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  // Data Type Dropdown
                  DropdownMenu<String>(
                    controller: _dataTypeController,
                    width: 200,
                    initialSelection: _dataTypes[0],
                    dropdownMenuEntries: [
                      for (var dataType in _dataTypes)
                        DropdownMenuEntry(label: dataType, value: dataType),
                    ],
                    searchCallback:
                        (
                          List<DropdownMenuEntry<String?>> entries,
                          String query,
                        ) {
                          return entries.indexWhere(
                            (e) => e.value!.contains(query),
                          );
                        },
                  ),

                  const SizedBox(width: 20),

                  // Field Name Input
                  SizedBox(
                    width: 300,
                    child: TextField(
                      controller: _fieldNameController,
                      decoration: const InputDecoration(
                        labelText: 'Field Name',
                        hintText: "Enter a field name",
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      minLines: 1,
                      maxLines: 1,
                    ),
                  ),

                  const SizedBox(width: 20),
                  // Required Checkbox
                  Column(
                    children: [
                      const Text('Required'),
                      Checkbox(
                        value: isRequired,
                        onChanged: (value) {
                          setState(() {
                            isRequired = value ?? false;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  ElevatedButton(
                    onPressed: () {
                      if (_fieldNameController.text.trim().isEmpty) return;
                      setState(() {
                        _fields.add(
                          FieldModel(
                            dataType: _dataTypeController.text.trim(),
                            fieldName: _fieldNameController.text.trim(),
                            isRequired: isRequired,
                          ),
                        );
                        _fieldsToJson();
                        _fieldNameController.clear();
                        isRequired = false;
                      });
                    },
                    child: const Text('Add Field'),
                  ),
                ],
              ),

              const SizedBox(height: 20),
              // Field Name Input
              SizedBox(
                // width: 400,
                // height: 200,
                child: TextField(
                  controller: _jsonController,
                  decoration: const InputDecoration(
                    labelText: 'From Json',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  // minLines: 5,
                  maxLines: 5,
                ),
              ),

              Text(_errorJson, style: TextStyle(color: Colors.red)),

              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  // print(_jsonController.text);
                  if (_jsonController.text.trim().isEmpty) return;

                  setState(() {
                    try {
                      _makeFieldsFromJson();
                      _errorJson = '';
                    } on FormatException catch (e) {
                      // setState(() {
                      _errorJson = 'Invalid JSON format: \n   ${e.message}';
                      _fields.clear();
                      // });
                    } catch (e) {
                      _errorJson = 'Error: \n   $e';
                      _fields.clear();
                    }
                  });
                },
                child: const Text('From Json'),
              ),
              const SizedBox(height: 20),
              _fields.isNotEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Fields:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _fields.length,
                          itemBuilder: (context, index) {
                            final field = _fields[index];
                            return ListTile(
                              title: Text(
                                style: TextStyle(color: Colors.blueGrey),
                                '${field.isRequired ? 'Required' : ""} ${field.dataType} ${field.fieldName}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () {
                                  setState(() {
                                    _fields.removeAt(index);
                                  });
                                },
                              ),
                            );
                          },
                        ),
                      ],
                    )
                  : SizedBox(),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  // Regenerate JSON from fields
                  if (_fields.isEmpty) return;
                  _fieldsToJson();
                },
                child: const Text('Regenerate Json'),
              ),
              const SizedBox(height: 50),
              ElevatedButton(
                onPressed: _generateClass,
                child: const Text('Generate Class'),
              ),
              const SizedBox(height: 20),
              if (_generatedClass.isNotEmpty)
                Card(
                  color: Colors.grey[100],
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: SelectableText(
                      _generatedClass,
                      // style: const TextStyle(fontFamily: 'monospace'),
                      style: const TextStyle(
                        // fontFamily: 'Source Sans Pro',
                        fontFamily: 'Consolas',
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _classNameController.dispose();
    _dataTypeController.dispose();
    _fieldNameController.dispose();
    _jsonController.dispose();
    super.dispose();
  }
}

class FieldModel {
  final String dataType;
  final String fieldName;
  final bool isRequired;

  FieldModel({
    required this.dataType,
    required this.fieldName,
    required this.isRequired,
  });
}
