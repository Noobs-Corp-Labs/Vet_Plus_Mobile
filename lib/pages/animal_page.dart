import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/utils/alerts/alert_dialog.dart';
import 'package:vet_plus/components/widgets/animal_card.dart';
import 'package:vet_plus/configs/pages_configs.dart';

class AnimalPage extends StatefulWidget {
  const AnimalPage({super.key});

  @override
  State<AnimalPage> createState() => _AnimalPageState();
}

class _AnimalPageState extends State<AnimalPage> {
  int _menuIndex = 0;

  void _setMenuIndex(int newIndex) {
    setState(() {
      _menuIndex = newIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    PagesConfigs screenConfig = PagesConfigs(context);
    AlertDialogContext dialogContext = AlertDialogContext(context);

    List<String> animalList = [
      'Bella',
      'Puppy',
      'Leia',
      'Ragnar',
      'Luke',
      'Sexta',
      'Jake',
      'Bangue',
      'Nenem',
      'Gorda',
      'Pepsi',
      'Coca'
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Animal List",
          style: TextStyle(fontSize: 30),
        ),
        centerTitle: true,
        leading: Builder(
          builder: (BuildContext context) {
            return IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
              tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
            );
          },
        ),
      ),
      body: Center(
          child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          SizedBox(
              height: screenConfig.viewHeight - 81,
              width: screenConfig.viewWidth * 0.9,
              child: ListView.builder(
                  scrollDirection: Axis.vertical,
                  itemCount: animalList.length,
                  itemBuilder: (context, index) {
                    final animalItem = animalList[index];
                    return AnimalCard(
                      height: screenConfig.viewHeight * 0.2,
                      cardContent: animalItem,
                    );
                  })),
        ],
      )),
      // floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: SizedBox(
              height: 70,
              width: 70,
              child: FloatingActionButton(
                shape: const CircleBorder(),
                onPressed: () {
                  dialogContext.showAlertDialog(
                      alertTitle: const Text("New Animal"),
                      alertContent: const Text(
                        "Added New Animal",
                        style: TextStyle(color: Colors.black),
                      ));
                },
                tooltip: 'Increment',
                child: const Icon(Icons.add),
              ),
            ),
          ),
        ],
      ),
      // bottomNavigationBar: CupertinoTabBar(
      //   height: 60,
      //   currentIndex: _menuIndex,
      //   onTap: (int index) {
      //     setState(() {
      //       _menuIndex = index;
      //     });
      //   },
      //   items: const <BottomNavigationBarItem>[
      //     BottomNavigationBarItem(
      //       icon: Icon(Icons.home),
      //       label: 'Home',
      //     ),
      //     BottomNavigationBarItem(
      //       icon: Icon(Icons.view_cozy),
      //       label: 'View Cozy',
      //     ),
      //     BottomNavigationBarItem(
      //       icon: SizedBox.shrink(),
      //       label: '',
      //     ),
      //     BottomNavigationBarItem(
      //       icon: Icon(Icons.create_new_folder),
      //       label: 'New Folder',
      //     ),
      //     BottomNavigationBarItem(
      //       icon: Icon(Icons.settings),
      //       label: 'Settings',
      //     ),
      //   ],
      // ),
    );
  }
}
