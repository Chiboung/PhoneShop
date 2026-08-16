import 'package:project_t1/Menu/about__us.dart';
import 'package:project_t1/Menu/contact_us.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:flutter/material.dart';

class NavigationMenu extends StatelessWidget {
  const NavigationMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text('Seng Chiboung'), 
            accountEmail: Text('seng_chiboung@sr.bb.edu.kh'),
            currentAccountPicture: CircleAvatar(
              child: ClipOval(
                child: Image.asset(
                  'assets/images/scb.JPG',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            decoration: BoxDecoration(color:AppColors.bgColor),
          ),
          ListTile(
            onTap: (){
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AboutUs()),
              );
            },
            leading: Icon(Icons.account_circle),
            title: const Text('About Us'),
            //trailing: Icon(Icons.arrow_forward_ios),
          ),
          ListTile(
            onTap: (){
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ContactUs()),
              );
            },
            leading: Icon(Icons.phone_in_talk),
            title: const Text('Contact Us'),
          ),
          const Divider(),
          ListTile(
            onTap: (){},
            leading: Icon(Icons.notifications),
            title: const Text('Promotions'),
          ),
          ListTile(
            onTap: (){},
            leading: Icon(Icons.question_mark),
            title: const Text('FAQs'),
          ),
          ListTile(
            onTap: (){},
            leading: Icon(Icons.message),
            title: const Text('Feedback'),
          ),
          ListTile(
            onTap: (){},
            leading: Icon(Icons.list_alt),
            title: const Text('Terms of use'),
          ),
          const Divider(),
          ListTile(
            onTap: (){},
            leading: Icon(Icons.person),
            title: const Text('My Profile'),
          ),
          ListTile(
            onTap: (){},
            leading: Icon(Icons.password),
            title: const Text('Change Password'),
          ),
          ListTile(
            onTap: (){},
            leading: Icon(Icons.logout),
            title: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}