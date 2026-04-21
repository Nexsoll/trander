import 'package:flutter/material.dart';

Widget pupMenu(
  List<String> data,
  Function(String)? onSelected, {
  bool isAll = true,
}) {
  return PopupMenuButton<String>(
      tooltip: null,
      enableFeedback: false,
      icon: const Icon(Icons.monetization_on, size: 25),
      itemBuilder: (context) {
        return [
          if (isAll)
            const PopupMenuItem<String>(
              value: 'All symbols',
              child: Text('All symbols'),
            ),
          ...data.map((String currency) {
            return PopupMenuItem<String>(
              value: currency,
              child: Text(currency),
            );
          }).toList(),
        ];
      },
      onSelected: onSelected);
}

Widget popUpMenuWithBottomSheet(
    BuildContext context, List<String> data, Function(String)? onSelected,
    {bool isAll = true}) {
  return IconButton(
    icon: const Icon(Icons.monetization_on, size: 25),
    onPressed: () {
      showModalBottomSheet(
        backgroundColor: Colors.white,
        context: context,
        isScrollControlled: true,
        builder: (context) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.9),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            padding: const EdgeInsets.all(14),
            height: MediaQuery.of(context).size.height * 0.4,
            child: Column(
              children: [
                const Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    'Select an option',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                const Divider(color: Colors.grey),

                // 🔹 قائمة العناصر مع التمرير
                Expanded(
                  child: ListView.builder(
                    itemCount: isAll ? data.length + 1 : data.length,
                    itemBuilder: (context, index) {
                      String item = isAll && index == 0
                          ? 'All symbols'
                          : data[index - (isAll ? 1 : 0)];
                      return ListTile(
                        leading: Icon(
                          Icons.trending_up,
                          color: Colors.blueAccent,
                        ),
                        tileColor: Colors.blueGrey.withOpacity(0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        title: Text(item,
                            style: const TextStyle(color: Colors.white)),
                        onTap: () {
                          onSelected?.call(item);
                          Navigator.pop(context);
                        },
                        trailing: Icon(
                          Icons.arrow_forward_ios,
                          size: 14,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
