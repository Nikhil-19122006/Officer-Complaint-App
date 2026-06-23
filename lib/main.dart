import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:convert';                           // encoding / decodeing JSON payloads
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';  // for device info like model , uptime,os version

void main() {
  runApp(const ComplaintApp());
}

class ComplaintApp extends StatelessWidget {              // stateless is used when we don't want ot update UI / immutable
  const ComplaintApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Complaint Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A3C6E),
          brightness: Brightness.light,
        ),
        useMaterial3: false,
        fontFamily: 'Roboto',
      ),
      home: const MainScreen(),
    );
  }
}
String ipAddress = "10.223.151.207";

class ComplaintModel {
  final String user_id;
  final String id;
  final String rank;
  final String name;
  final String command;
  final String station;
  final String area;
  final String subArea;
  final String complaint_type;
  final String comment;
  final DateTime submittedAt;
  final String status;

  ComplaintModel({                                  // a constructor is made acc to which these if we call this fxn we require this compulsary
    required this.user_id,
    required this.id,
    required this.rank,
    required this.name,
    required this.command,
    required this.station,
    required this.area,
    required this.subArea,
    required this.complaint_type,
    required this.comment,
    required this.submittedAt,
    required this.status,
  });

  // Re-added for status manipulation
  ComplaintModel copyWith({String? status}) {               //  not - inbuilt but used to create a copy if we want to change any
    return ComplaintModel(                                  // value like status  pending ---> Resolved
      user_id: user_id,
      id: id,
      rank: rank,   // take old value
      name: name,
      command: command,
      station: station,
      area: area,
      subArea: subArea,
      complaint_type: complaint_type,
      comment: comment,
      submittedAt: submittedAt,
      status: status ?? this.status,   // take old value or the new one
    );
  }

  Map<String, dynamic> toMap() {          // converting into map("key" : "value" ) pair
    return {
      'user_id': user_id,
      'id': id,
      'rank': rank,
      'name': name,
      'command': command,
      'station': station,
      'area': area,
      'subArea': subArea,                          // we can't use it like this for extracting a particular data
      'complaint_type': complaint_type,
      'comment': comment,
      'submittedAt': submittedAt.toIso8601String(),
      'status': status,
    };
  }

  factory ComplaintModel.fromMap(Map<String, dynamic> map) {      //  not in-built .fromMap(constructor) convert this map(data) into object form
    return ComplaintModel(
      user_id: map['user_id'] ?? '',
      id: map['id'] ?? '',
      rank: map['rank'] ?? '',
      name: map['name'] ?? '',                                // it returns a object and then we can use it complaint[name]
      command: map['command'] ?? '',
      station: map['station'] ?? '',
      area: map['area'] ?? '',
      subArea: map['subArea'] ?? '',
      complaint_type: map['complaint_type'] ?? '',
      comment: map['comment'] ?? '',
      submittedAt: DateTime.parse(map['submittedAt']),
      status: map['status'] ?? 'Pending',
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final List<ComplaintModel> _complaints = [];
  final List<Map<String,dynamic>> _feedbacks=[];

  // ✅ ADD THIS REFRESH KEY
  Key _satisfactionRefreshKey = UniqueKey();

  // ✅ Active fields list declared correctly
  List<String> _activeFeedbackFields = [];
  bool _isDashboardLoading = false;
  bool complaintFlag= true;
  bool viewcomplaintFlag=true;
  bool satisfactionFlag=true;
  bool viewfeedbackFlag=true;
  bool _isChatOpen = false;
  String? selectedComplaintType;

  @override
  void initState() {
    super.initState();
    // Run the initialization in a guaranteed order
    _initializeAppData();
  }
  // ✅ FIX: Wait for local storage to load BEFORE trying to fetch network data or clean anything
  Future<void> _initializeAppData() async {

    // Step 1: Run ALL local storage functions at the same time
    await Future.wait([
      _loadLocalAppSettings(),
      _loadStoredComplaints(),
      _loadStoredFeedbacks(),    // it will load with api fetch to see what column are available but only ONLINE WORK
      _loadStoredActiveFields(),   // 🔥 NEW: Load the offline fields so the Feedback Screen isn't blank  from local
    ]);

    // Step 2: Now that local data is loaded, run ALL network functions at the same time
    await Future.wait([
      _fetchFeedbackFields(),  // ONLY THEN fetch the fields from the database and clean the old columns
      _loadAppSettings(),
    ]);
  }

  Future<void> _fetchFeedbackFields() async {
    try {
      final response = await http.get(
        Uri.parse("http://$ipAddress/complaint_api/get_feedback_fields.php"),
      ).timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            _activeFeedbackFields = (data['fields'] as List).map((item) => item.toString()).toList();       // it stores each column ,into string list
          });
          // 🔥 NEW: Save the fields locally so they exist when the net is cut off!
          final prefs = await SharedPreferences.getInstance();
          await prefs.setStringList('local_active_fields',  _activeFeedbackFields);

          // ✅ It cleans all the columns values not present in the new DB or _activeFeedbackFields(FEEDBACK SCREEN ) pe jo dikhe ga usse remove kar dega
          _cleanLocalFeedbacks();
        }
      }
    } catch (e) {
      debugPrint("Error fetching feedback fields: $e");
    }
  }

  // 🟢 LOAD SETTINGS FROM LOCAL STORAGE (OFFLINE MODE)
  Future<void> _loadLocalAppSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // If we have saved settings before, use them!
    if (prefs.containsKey('complaintFlag')) {
      setState(() {
        complaintFlag = prefs.getBool('complaintFlag') ?? true;
        viewcomplaintFlag = prefs.getBool('viewcomplaintFlag') ?? true;
        satisfactionFlag = prefs.getBool('satisfactionFlag') ?? true;
        viewfeedbackFlag = prefs.getBool('viewfeedbackFlag') ?? true;
      });
    }
  }

  //app settings
  Future<void> _loadAppSettings() async {
    print("LOAD APP SETTINGS CALLED");
    try {
      final response = await http.get(
            Uri.parse("http://$ipAddress/complaint_api/app_settings.php"),
      ).timeout(const Duration(seconds: 3)); ;

      final data = jsonDecode(response.body);
      print(data);

      if (data['success'] == true) {
        // Read values from API
        final cFlag = data['complaint_flag'] == 1;
        final vcFlag = data['view_complaint_flag'] == 1;
        final sFlag = data['satisfaction_flag'] == 1;
        final vfFlag = data['view_feedback_flag'] == 1;
        // Update the screen
        setState(() {
          complaintFlag = cFlag;
          viewcomplaintFlag = vcFlag;
          satisfactionFlag = sFlag;
          viewfeedbackFlag = vfFlag;
        });

        // ✅ SAVE TO LOCAL STORAGE FOR NEXT TIME (when offline)
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('complaintFlag', cFlag);
        await prefs.setBool('viewcomplaintFlag', vcFlag);
        await prefs.setBool('satisfactionFlag', sFlag);
        await prefs.setBool('viewfeedbackFlag', vfFlag);
      }
    } catch (e) {
      debugPrint("Error loading app settings: $e");
    }
  }


  // ✅ NEW: Permanently deletes outdated columns from local storage
  Future<void> _cleanLocalFeedbacks() async {
    if (_feedbacks.isEmpty || _activeFeedbackFields.isEmpty) return;

    bool dataChanged = false;

    for (int i = 0; i < _feedbacks.length; i++) {
      final feedback = _feedbacks[i];
      final keysToRemove = <String>[];           // store kya kya remove karna hai

      for (var key in feedback.keys) {
        if (key != 'submittedAt' && key != 'uptime' && key != 'id') {
          if (!_activeFeedbackFields.contains(key)) {
            keysToRemove.add(key); // jo jo column present nahi hai in new DB store that column name
          }
        }
      }

      if (keysToRemove.isNotEmpty) {
        for (var key in keysToRemove) {
          feedback.remove(key); // Actually remove them
        }
        dataChanged = true;
      }
    }

    if (dataChanged) {
      final prefs = await SharedPreferences.getInstance();
      List<String> serializedList = _feedbacks.map((item) => jsonEncode(item)).toList();                   // STORE NEW DATA LOCALLY
      await prefs.setStringList('local_feedbacks', serializedList);
      setState(() {});
      debugPrint("Local storage synced and cleaned!");
    }
  }

  // Load complaints from local cache
  Future<void> _loadStoredComplaints() async {
    try {
      final prefs = await SharedPreferences.getInstance();  // opens / creates the exisiting file(the local storage on app)
      final List<String>? serializedData = prefs.getStringList('local_complaints');    // convert whole data in local_complaint into string

      if (serializedData != null) {
        setState(() {
          _complaints.clear();   // to avoid multiple occurence of data
          _complaints.addAll(
              serializedData.map((item) => ComplaintModel.fromMap(jsonDecode(item))).toList()      // convert all the complaints into json string form and add to complaint list
          );      // .map() is acting like a loop for all complaints[item=i] , while item is a whole string , it makes into (key:value) pair
        });
      }
    } catch (e) {
      debugPrint("Error reading storage: $e");
    }
  }

  // 🟢 LOAD CACHED FIELDS FOR OFFLINE MODE
  Future<void> _loadStoredActiveFields() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? storedFields = prefs.getStringList('local_active_fields');

      if (storedFields != null && storedFields.isNotEmpty) {
        setState(() {
          _activeFeedbackFields = storedFields;
        });
      }
    } catch (e) {
      debugPrint("Error reading active fields: $e");
    }
  }

  // Load feedbacks from local cache    (ONLY IF INTERNET IS AVAILABLE)
  Future<void> _loadStoredFeedbacks() async {
    try {
      final prefs = await SharedPreferences.getInstance();  // opens / creates the exisiting file(the local storage on app)
      final List<String>? serializedData = prefs.getStringList('local_feedbacks');    // convert whole data in local_feedbacks into string

      if (serializedData != null) {
        setState(() {
          _feedbacks.clear();   // to avoid multiple occurence of data
          _feedbacks.addAll(
              serializedData.map((item) => Map<String, dynamic>.from(jsonDecode(item))).toList() // SAFELY CONVERTED TO MAP LIST
          );
        });
      }
    } catch (e) {
      debugPrint("Error reading storage: $e");
    }
  }

  // API Client Method: Check latest status from MySQL and update state
  Future<void> _syncComplaintStatuses() async {
    if (_complaints.isEmpty) return;

    try {
      // Extract local complaint IDs and strip the '#' character
      final List<String> ids = _complaints.map((c) {
        return c.id.startsWith('#') ? c.id.substring(1) : c.id;      //  store all the complaint_id removing # into ids(array)
      }).toList();

      final response = await http.post(
        Uri.parse("http://"
            "$ipAddress/complaint_api/get_statuses.php"),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'complaint_ids': ids}),   // send all the  ids in json format with variable complaint_ids
      ).timeout(const Duration(seconds: 3)); ;

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);   // convert the response from JSON into map

        if (responseData['status'] == 'success') {
          final Map<String, dynamic> dbStatuses = responseData['statuses'];  //load into map dbStatues
          bool isUpdated = false;

          setState(() {
            for (int i = 0; i < _complaints.length; i++) {         //for all the complaint remove #
              final rawId = _complaints[i].id.startsWith('#')
                  ? _complaints[i].id.substring(1)
                  : _complaints[i].id;

              if (dbStatuses.containsKey(rawId)) {          // if that complaint_id present in the response
                // Normalize casing (e.g. 'pending' -> 'Pending')
                final String rawStatus = dbStatuses[rawId].toString();    // get the status
                final String normalizedStatus = _toTitleCase(rawStatus);   // make first letter capital

                if (_complaints[i].status != normalizedStatus) {            // change the status
                  _complaints[i] = _complaints[i].copyWith(status: normalizedStatus);    // use of copywith to change status
                  isUpdated = true;
                }
              }
            }
          });

          // Save back to SharedPreferences if updates occurred
          if (isUpdated) {
            final prefs = await SharedPreferences.getInstance();
            List<String> serializedList = _complaints.map((item) => jsonEncode(item.toMap())).toList();  // same store updated data in s.list
            await prefs.setStringList('local_complaints', serializedList);   //  update in the local_complaint
          }
        }
      }
    } catch (e) {
      debugPrint("Error syncing statuses from server: $e");
    }
  }

  // Capitalize strings safely (e.g., 'in progress' -> 'In Progress')
  String _toTitleCase(String text) {                                      // make first letter Captial
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  // Save new complaint locally into local disk
  Future<void> _addComplaint(ComplaintModel complaint) async {
    setState(() {
      _complaints.add(complaint);
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> serializedList = _complaints
          .map((item) => jsonEncode(item.toMap()))
          .toList();

      await prefs.setStringList('local_complaints', serializedList);
    } catch (e) {
      debugPrint("Error writing to storage: $e");
    }
  }


  // SAVE FEEDBACK LOCALLY

  Future<void> _addFeedback(Map<String,dynamic> feedback) async {

    // ADD Inject the current time locally so the UI can display it!
    if (!feedback.containsKey('submittedAt')) {
      feedback['submittedAt'] = DateTime.now().toIso8601String();
    }

    setState(() {
      _feedbacks.add(feedback);
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> serializedList = _feedbacks
          .map((item) => jsonEncode(item))
          .toList();

      await prefs.setStringList('local_feedbacks', serializedList);
    } catch (e) {
      debugPrint("Error writing to storage: $e");
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(

    floatingActionButton: SizedBox(
    width: 60,  // Increases overall width (default is usually 56)
      height: 60, // Increases overall height
      child: FloatingActionButton(
        onPressed: () {
          setState(() {
            _isChatOpen = !_isChatOpen; // Toggle the popup
          });
        },
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isChatOpen ? Icons.close : Icons.support_agent,
              size: 34, // Scaled up from 24
            ),
            const SizedBox(height: 1), // Minimal spacing to keep text balanced
            Text(
              _isChatOpen ? "Close" : "Help",
              style: const TextStyle(
                fontSize: 10, // Scaled up from 11
                fontWeight: FontWeight.bold, // Bolded for extra legibility
              ),
            ),
          ],
        ),
      ),
    ),
        body: Stack(
          children: [
              RefreshIndicator(
                  color: const Color(0xFF1A3C6E), // Makes the spinner match your app theme
                  onRefresh: () async {
                    // You can optionally refresh other things here too:
                    await Future.wait([
                    _loadAppSettings(),      // 🔥 This runs whenever the user pulls down from the top of the screen!
                    if (viewcomplaintFlag)  _syncComplaintStatuses(),
                    if (satisfactionFlag)  _fetchFeedbackFields(),
                    ]);

                  },
                  child: IndexedStack(         // stack with components and index to select one child
                    index: _selectedIndex,
                    children: [
                      if(complaintFlag)
                      ComplaintFormScreen(onSubmit: _addComplaint),
                      if(viewcomplaintFlag)
                      DashboardScreen(complaints: _complaints, isLoading: _isDashboardLoading),
                      if(satisfactionFlag)
                        SatisfactionScreen(key: _satisfactionRefreshKey, onSubmit : _addFeedback),
                      if(viewfeedbackFlag)
                      FeedbackScreen(feedbacks: _feedbacks,activeDbFields: _activeFeedbackFields),

                    ],
                  ),
                ),
            if (_isChatOpen)
              Positioned(
                bottom: 80, // Sits right above the floating action button
                right: 16,
                child: _buildChatBubble(),
              ),
            ],
        ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) async {
          setState(() {
            _selectedIndex = index;
          });

          if (index == 1) {
            setState(() => _isDashboardLoading = true);
            await _loadStoredComplaints();
            await _syncComplaintStatuses();
            if (mounted) setState(() => _isDashboardLoading = false);
          }
          // 🟢 4. Force the Feedback Screen to fetch new database columns!
          else if (index == 2) {
            await _fetchFeedbackFields();
          }
        },
        destinations: [
          if(complaintFlag)
          NavigationDestination(
            icon: Icon(Icons.edit_document),
            label: 'File Complaint',
          ),
          if(viewcomplaintFlag)
          NavigationDestination(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          if(satisfactionFlag)
            NavigationDestination(
              icon: Icon(Icons.sentiment_satisfied_alt_rounded),
              label: 'Satisfaction',
            ),
          if(viewfeedbackFlag)
          NavigationDestination(
            icon: Icon(Icons.feedback_outlined),
            label: 'Feedbacks',
          ),
        ],
      ),
    );
  }
  // 🟢 3. The Custom UI for the Chat Bubble
  Widget _buildChatBubble() {
    return Material(
      elevation: 10,
      shadowColor: Colors.black.withOpacity(0.2),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 260,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    // Green online indicator dot
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Color(0xFF4CAF50), // Vibrant Green
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Support Bot',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Color(0xFF2D3748), // Sleek dark text
                      ),
                    ),
                  ],
                ),
                // Optional: a small close button in the corner
                GestureDetector(
                  onTap: () => setState(() => _isChatOpen = false),
                  child: const Icon(Icons.close_rounded, size: 20, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              "Hi there! I'm here to help. 👋",
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF4A5568),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            // Button to actually launch your ChatbotScreen
            SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton(
                onPressed: () {
                  setState(() => _isChatOpen = false); // Close popup

                  // Navigate to your actual chat screen
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ChatbotScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade50,
                  foregroundColor: Colors.teal.shade700,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Start Chat',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}



class ComplaintFormScreen extends StatefulWidget {
  final Function(ComplaintModel) onSubmit;

  const ComplaintFormScreen({super.key, required this.onSubmit});

  @override
  State<ComplaintFormScreen> createState() => _ComplaintFormScreenState();
}

class _ComplaintFormScreenState extends State<ComplaintFormScreen> {
  final _formKey = GlobalKey<FormState>();             // key allowes to use fxn like .validate()
  final _nameController = TextEditingController();          // store text value from user  using connector of (TEXT FIELD EDITOR)
  final _commentController = TextEditingController();
  final _user_idController = TextEditingController();

  String? _selectedRank;
  String? _selectedCommand;
  String? _selectedStation;
  String? _selectedArea;
  String? _selectedSubArea;
  String? _selectedComplaint_type;
  int _charCount = 0;
  bool _isLoading = false;

  final List<String> _ranks = [
    'Private', 'Lance Corporal', 'Corporal', 'Sergeant',
    'Staff Sergeant', 'Warrant Officer', 'Second Lieutenant',
    'Lieutenant', 'Captain', 'Major', 'Lieutenant Colonel', 'Colonel',
    'Brigadier', 'Major General', 'Lieutenant General', 'General',
  ];

  final List<String> _commands = ['X', 'Y', 'Z'];
  final List<String> _complainttype = ['application-related issue', 'sms', 'handset-network issue', 'data service', 'rank updation'];

  final Map<String, List<String>> _stationOptions = {
    'X': ['X1', 'X2', 'X3', 'X4', 'X5'],
    'Y': ['Y1', 'Y2', 'Y3', 'Y4', 'Y5'],
    'Z': ['Z1', 'Z2', 'Z3', 'Z4', 'Z5'],
  };

  final List<String> _areas = ['A', 'B', 'C', 'D'];

  final Map<String, List<String>> _subAreas = {
    'A': ['A1', 'A2', 'A3', 'A4'],
    'B': ['B1', 'B2', 'B3', 'B4'],
    'C': ['C1', 'C2', 'C3', 'C4'],
    'D': ['D1', 'D2', 'D3', 'D4'],
  };

  void _updateCharCount(String text) {
    setState(() => _charCount = text.length);           // count character
  }

  // INCOMPLETE FORM ERROR
  Future<void> _submitComplaintToXampp() async {
    if (_selectedRank == null ||
        _selectedCommand == null ||
        _selectedStation == null ||
        _selectedArea == null ||
        _selectedComplaint_type == null ||
        _selectedSubArea == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(                                         // Showing a pop up text for some second
          content: Text('Please select all dropdown fields'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_nameController.text.trim().isEmpty ||
        _user_idController.text.trim().isEmpty ||
        _commentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User id, Name and complaint cannot be empty'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    //  API CONNECTION WITH DB TO STORE COMPLAINT
    // GET API USED

    final Uri url = Uri.http('$ipAddress', '/complaint_api/complaint_booking.php', {        // go to this place with these details
      'user_id': _user_idController.text.trim(),    // to get what user has typed
      'rank': _selectedRank!,                      // ! shows it is not null
      'name': _nameController.text.trim(),           // .trim()  remove begin and end spaces
      'cmd': _selectedCommand!,
      'station': _selectedStation!,
      'area': _selectedArea!,
      'subarea': _selectedSubArea!,
      'complaint': _commentController.text.trim(),
      'complaint_type': _selectedComplaint_type!,
    });

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 2));

      if (response.statusCode == 200 || response.statusCode == 201) {          // 201 is used to see if it is created a new row in DB
        final responseData = jsonDecode(response.body);                        //   convert into map
        final String dbGeneratedId = responseData['complaint_id'].toString();   // get complaint_id and convert into string

        final complaint = ComplaintModel(
          user_id: _user_idController.text.trim(),
          id: '#$dbGeneratedId',
          rank: _selectedRank!,
          name: _nameController.text.trim(),
          command: _selectedCommand!,
          station: _selectedStation!,
          area: _selectedArea!,
          subArea: _selectedSubArea!,
          comment: _commentController.text.trim(),
          complaint_type: _selectedComplaint_type!,
          submittedAt: DateTime.now(),
          status: 'Pending',
        );

        widget.onSubmit(complaint);

        if (mounted) setState(() => _isLoading = false);     // if state class is still running so muounted==true(bool)
        _showSuccessDialog('#$dbGeneratedId');

      } else {
        final errorBody = jsonDecode(response.body);                         // if not created show error
        throw Exception(errorBody['error'] ?? 'Error code: ${response.statusCode}');
      }

    } catch (error) {
      if (mounted) {
        setState(() => _isLoading = false);
        Future.delayed(Duration.zero, () {
          if (!mounted) return; // double check the user didn't leave the screen
          // 🟢 Dialog Box for Offline Notification
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                      16), // Rounded corners to match your UI
                ),
                title: const Row(
                  children: [
                    Icon(Icons.wifi_off, color: Colors.orange, size: 28),
                    SizedBox(width: 10),
                    Text('No Server',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                content: const Text(
                  'Server in not connected properly',
                  style: TextStyle(fontSize: 15),
                ),
                actions: [
                  TextButton(
                    style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF1A3C6E),
                        // Matches your app's theme color
                        backgroundColor: const Color(0xFF1A3C6E).withOpacity(
                            0.05),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        )

                    ),
                    onPressed: () {
                      Navigator.of(context).pop(); // Closes the dialog box
                    },
                    child: const Text('OK'),
                  ),
                ],
              );
            },
          );
        });
      }
    }
  }

  void _showSuccessDialog(String id) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF1A3C6E).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle, color: Color(0xFF1A3C6E), size: 36),
            ),
            const SizedBox(height: 16),
            const Text(
              'Complaint Submitted',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF1A3C6E).withOpacity(0.2)),
              ),
              child: Text(
                '$id is your request ID code for this complaint',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF1A3C6E),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please save this ID for future reference.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () {
                Navigator.pop(context);
                _resetForm();
              },
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFF1A3C6E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('OK'),
            ),
          ),
        ],
      ),
    );
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _commentController.clear();
    _user_idController.clear();
    setState(() {
      _selectedRank = null;
      _selectedCommand = null;
      _selectedStation = null;
      _selectedArea = null;
      _selectedSubArea = null;
      _selectedComplaint_type = null;
      _charCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3C6E),
        foregroundColor: Colors.white,
        title: const Text('File a Complaint', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        centerTitle: true,
        elevation: 0,
      ),
      body: Form(                                    // it allows TEXT FIELD EDITOR that allows Validation and on changed
        key: _formKey,
        child: ListView(                     // can act as both row and col
          padding: const EdgeInsets.all(16),
          children: [
            _sectionCard(
              title: 'Personal Details',
              icon: Icons.person_outline,
              children: [
                _buildTextField(
                  controller: _user_idController,         // allowing controller to use
                  label: 'User ID',
                  icon: Icons.badge,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'User ID is required' : null,    // inbuilt validator see about v
                ),
                const SizedBox(height: 14),
                _buildDropdown(
                  label: 'Rank',
                  value: _selectedRank,
                  items: _ranks,
                  onChanged: (v) => setState(() => _selectedRank = v),       // real time change the value and give it to the container
                  validator: (v) => v == null ? 'Please select a rank' : null,
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  icon: Icons.badge_outlined,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'Unit Information',
              icon: Icons.military_tech_outlined,
              children: [
                _buildDropdown(
                  label: 'Command',
                  value: _selectedCommand,
                  items: _commands,
                  onChanged: (v) => setState(() {
                    _selectedCommand = v;
                    _selectedStation = null;
                  }),
                  validator: (v) => v == null ? 'Please select a command' : null,
                ),
                const SizedBox(height: 14),
                _buildDropdown(
                  label: 'Station',
                  value: _selectedStation,
                  items: _selectedCommand != null ? _stationOptions[_selectedCommand]! : [],
                  onChanged: _selectedCommand != null
                      ? (v) => setState(() => _selectedStation = v)
                      : null,
                  validator: (v) => v == null ? 'Please select a station' : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'Area Details',
              icon: Icons.map_outlined,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildDropdown(
                        label: 'Area',
                        value: _selectedArea,
                        items: _areas,
                        onChanged: (v) => setState(() {
                          _selectedArea = v;
                          _selectedSubArea = null;
                        }),
                        validator: (v) => v == null ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDropdown(
                        label: 'Sub Area',
                        value: _selectedSubArea,
                        items: _selectedArea != null ? _subAreas[_selectedArea]! : [],
                        onChanged: _selectedArea != null ? (v) => setState(() => _selectedSubArea = v) : null,
                        validator: (v) => v == null ? 'Required' : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'Complaint Details',
              icon: Icons.comment_outlined,
              children: [
                Column(
                  children: [
                    _buildDropdown(
                      label: 'Complaint_Type',
                      value: _selectedComplaint_type,
                      items: _complainttype,
                      onChanged: (v) => setState(() => _selectedComplaint_type = v),
                      validator: (v) => v == null ? 'Please select a complaint type' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _commentController,
                      maxLines: 4,
                      maxLength: 50,
                      maxLengthEnforcement: MaxLengthEnforcement.enforced,   // allow only 50 characters
                      onChanged: _updateCharCount,
                      decoration: InputDecoration(
                        hintText: 'Describe your complaint here...',
                        hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                        filled: true,
                        fillColor: const Color(0xFFF8F9FB),
                        counterText: "",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF1A3C6E)),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.red),
                        ),
                        contentPadding: const EdgeInsets.all(14),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Comment is required';
                        return null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '$_charCount / 50 characters',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading
                    ? null
                    : () {
                  if (_formKey.currentState!.validate()) {        // checks all the validator values , if they are null or not
                    _submitComplaintToXampp();
                  }
                },
                icon: _isLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_rounded, size: 20),
                label: Text(_isLoading ? 'Processing...' : 'Submit Complaint', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A3C6E),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF1A3C6E)),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A3C6E))),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        prefixIcon: Icon(icon, size: 20, color: Colors.grey.shade500),
        filled: true,
        fillColor: const Color(0xFFF8F9FB),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF1A3C6E))),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.red)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required void Function(String?)? onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      validator: validator,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        filled: true,
        fillColor: const Color(0xFFF8F9FB),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF1A3C6E))),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.red)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      items: items.map((item) => DropdownMenuItem(value: item, child: Text(item, style: const TextStyle(fontSize: 14)))).toList(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();          // remove the value after submit button
    _commentController.dispose();
    _user_idController.dispose();
    super.dispose();
  }
}

// DASHBOARD


class DashboardScreen extends StatelessWidget {
  final List<ComplaintModel> complaints;

  final bool isLoading;
  const DashboardScreen({super.key, required this.complaints, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3C6E),
        foregroundColor: Colors.white,
        title: const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        centerTitle: true,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF1A3C6E)),      // showing loading icon
            SizedBox(height: 16),
            Text(
              'Loading complaints...',
              style: TextStyle(color: Colors.grey, fontSize: 15),
            ),
          ],
        ),
      )
          : complaints.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text('No complaints submitted yet', style: TextStyle(color: Colors.grey.shade500, fontSize: 15)),
          ],
        ),
      )
          : Column(
        children: [
          Container(
            color: const Color(0xFF1A3C6E),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Row(
              children: [
                _statBadge('${complaints.length}', 'Total'),
                const SizedBox(width: 12),
                _statBadge(
                  '${complaints.where((c) => c.submittedAt.day == DateTime.now().day).length}',
                  'Today',
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: complaints.length,            // allows to run itembuilder these many times
              itemBuilder: (context, index) {
                final c = complaints[complaints.length - 1 - index];
                return _ComplaintCard(complaint: c);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBadge(String count, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(count, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  final ComplaintModel complaint;

  const _ComplaintCard({required this.complaint});

  // Dynamic background color mapping based on status
  Color _getStatusBgColor(String status) {                       // it is a function
    switch (status.toLowerCase()) {
      case 'resolved':
        return Colors.green.shade100;
      case 'rejected':
        return Colors.red.shade100;
      case 'in progress':
        return Colors.blue.shade100;
      case 'pending':
      default:
        return Colors.orange.shade100;
    }
  }

  // Dynamic text color mapping based on status
  Color _getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
        return Colors.green.shade800;
      case 'rejected':
        return Colors.red.shade800;
      case 'in progress':
        return Colors.blue.shade800;
      case 'pending':
      default:
        return Colors.orange.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF0F4FF),
              borderRadius: BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 4),
                    Text(
                      complaint.id,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1A3C6E), fontSize: 15),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusBgColor(complaint.status),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        complaint.status,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _getStatusTextColor(complaint.status),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(complaint.submittedAt),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoChip(Icons.badge_outlined, complaint.user_id),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _infoChip(Icons.military_tech_outlined, complaint.rank),
                        const SizedBox(width: 8),
                        Expanded(child: Text(complaint.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _detailItem(Icons.account_tree_outlined, complaint.command),
                    const SizedBox(width: 16),
                    _detailItem(Icons.location_on_outlined, complaint.station),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _areaBadge('Area ${complaint.area}'),
                    const SizedBox(width: 8),
                    _areaBadge(complaint.subArea),
                  ],
                ),
                if (complaint.comment.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _areaBadge(complaint.complaint_type),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.comment_outlined, size: 14, color: Colors.grey.shade500),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              complaint.comment,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.4),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEFF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF1A3C6E)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF1A3C6E), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _detailItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.grey.shade500),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _areaBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1A3C6E).withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF1A3C6E), fontWeight: FontWeight.w600)),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// FEEDBACK SCREEN


class FeedbackScreen extends StatelessWidget {
  final List<Map<String,dynamic>> feedbacks;               // get a list of all FEEDBACKS(map of (all the types like  "voice call" : "values/50"))
  final List<String> activeDbFields;
  const FeedbackScreen({
    super.key,
    required this.feedbacks,
    required this.activeDbFields,
  });

  // Helper function to format dynamic DB column names to UI Titles (e.g., "voice_call" -> "Voice Call")
  String _formatColumnTitle(String column) {
    return column.split('_').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Matching the dashboard background
      appBar: AppBar(
        title: const Text('Feedback History'),
        backgroundColor: const Color(0xFF1A3C6E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: feedbacks.isEmpty
          ? const Center(
        child: Text(
          'No feedback submitted yet',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: feedbacks.length,            // all feedback#1/2/3 one by one
        itemBuilder: (context, index) {

          // Show newest feedback first
          final feedback = feedbacks[feedbacks.length - 1 - index];

          // EXTRACT DYNAMIC FIELDS:
          // We filter out keys that aren't slider scores (like submittedAt, id, and uptime) and it get the keys of voice call ,sms call etc into list
          final dynamicKeys = feedback.keys.where((key) =>
              activeDbFields.contains(key)
          ).toList();

          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Header
                  Text(
                    'Feedback #${feedbacks.length - index}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A3C6E),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Timestamp   we are getting it from _add feedback function
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 14, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        'Submitted: ${feedback['submittedAt'] != null
                            ? "${DateTime.parse(feedback['submittedAt']).day}-${DateTime.parse(feedback['submittedAt']).month}-${DateTime.parse(feedback['submittedAt']).year} ${DateTime.parse(feedback['submittedAt']).hour}:${DateTime.parse(feedback['submittedAt']).minute.toString().padLeft(2, '0')}"
                            : "Recently"}', // Safely handles missing dates!
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                      ),
                    ],
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),

                  // DYNAMIC LOOP: Build text rows for every single feedback slider
                  ...dynamicKeys.map((key) {
                    // Ensure we extract the number safely, handling both doubles and ints
                    final rawValue = feedback[key];
                    final int displayValue = (rawValue is double)         // if it is floating then into integer
                        ? rawValue.toInt()
                        : int.tryParse(rawValue.toString()) ?? 0;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatColumnTitle(key),             // get the title heading
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F4F8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '$displayValue%',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1A3C6E),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                ],
              ),
            ),
          );
        },
      ),
    );
  }
}


// SATISFACTION

// Local Storage  = feedback_columns (it only contain db fields)
// API _fetchfeedbackfield   ===> live db field fetch

class SatisfactionScreen extends StatefulWidget {
  final Function(Map<String, dynamic>) onSubmit;
  const SatisfactionScreen({
    super.key,
    required this.onSubmit,
  });
  @override
  State<SatisfactionScreen> createState() => _SatisfactionScreenState();
}
class _SatisfactionScreenState extends State<SatisfactionScreen> {
  static const platform = MethodChannel('device_uptime');


  bool _isLoading = false;

  // State Management
  List<String> _feedbackFields = [];
  Map<String, double> feedbackValues = {};
  //bool _isLoading = true;
  bool _isSubmitting = false;
  @override
  void initState() {
    super.initState();
    _loadColumnsFromLocal();
  }

  //  1. LOAD FROM LOCAL STORAGE (Runs immediately)
  Future<void> _loadColumnsFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final storedColumns = prefs.getStringList('feedback_columns');
    if (storedColumns != null && storedColumns.isNotEmpty) {
      setState(() {
        _feedbackFields = storedColumns;

        // Initialize the local fields with the default value of 50.0
        feedbackValues.clear();
        for (var field in _feedbackFields) {
          feedbackValues[field] = 50.0;
        }
      });
    } else {
      // If nothing is local (first time open), fetch from API
      await _fetchFeedbackFields();
    }
  }

  // Calculate the average of all sliders dynamically
  int get _overallScore {
    if (feedbackValues.isEmpty) return 0;
    double total = feedbackValues.values.fold(0, (sum, val) => sum + val);
    return (total / feedbackValues.length).round();
  }
  Future<int> _getDeviceUptime() async {
    try {
      final int uptime = await platform.invokeMethod<int>('getUptime') ?? 0;
      return uptime;
    } on PlatformException catch (e) {
      debugPrint("Failed to get uptime: ${e.message}");
      return 0;
    }
  }

  // fetch COLUMN FROM API and store in a list and local storage  and assign value=50 intially

  Future<void> _fetchFeedbackFields() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        // Replace with your actual IP if testing on physical device
        Uri.parse("http://$ipAddress/complaint_api/get_feedback_fields.php"),
      ).timeout(const Duration(seconds: 3)); ;
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> fields = data['fields'];
          final List<String> fetchedColumns = fields.map((item) => item.toString()).toList();
          setState(() {
            _feedbackFields = fetchedColumns;
            // Initialize all dynamic fields with a default value of 50.0

            feedbackValues.clear(); // Clear old values before setting new ones
            for (var field in _feedbackFields) {
              feedbackValues[field] = 50.0;
            }
            _isSubmitting = false;
            _isLoading = false;
          });

          // ✅ NEW: Save the fetched fields into local storage!
          final prefs = await SharedPreferences.getInstance();
          await prefs.setStringList('feedback_columns', fetchedColumns);
        }
      }
    } catch (e) {
      debugPrint("Error fetching feedback fields: $e");
      if (mounted) {
        setState(() => _isLoading = false);

        Future.delayed(Duration.zero, () {
          if (!mounted) return; // double check the user didn't leave the screen
          // 🟢 Dialog Box for Offline Notification
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                      16), // Rounded corners to match your UI
                ),
                title: const Row(
                  children: [
                    Icon(Icons.wifi_off, color: Colors.orange, size: 28),
                    SizedBox(width: 10),
                    Text('No Internet',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                content: const Text(
                  'Check Internet connectivity and network stability ',
                  style: TextStyle(fontSize: 15),
                ),
                actions: [
                  TextButton(
                    style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF1A3C6E),
                        // Matches your app's theme color
                        backgroundColor: const Color(0xFF1A3C6E).withOpacity(
                            0.05),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        )

                    ),
                    onPressed: () {
                      Navigator.of(context).pop(); // Closes the dialog box
                    },
                    child: const Text('OK'),
                  ),
                ],
              );
            },
          );
        });
      }
    }
  }

  Future<void> _submitFeedback() async {
    setState(() => _isSubmitting = true);
    final uptime = await _getDeviceUptime();
    final Map<String, dynamic> payload = Map<String, dynamic>.from(feedbackValues);
    payload['uptime'] = uptime;

    try {
      final response = await http.post(
        Uri.parse("http://$ipAddress/complaint_api/user_feedback.php"),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          widget.onSubmit(payload);

          if (mounted) {
            showCustomDialog(
              context: context,
              title: 'Success',
              message: 'Your Feedback has been submitted',
            );
            setState(() {
              for (var field in _feedbackFields) {
                feedbackValues[field] = 50.0;
              }
              _isSubmitting = false;
            });
          }
        }
        // 🚨 CRITICAL FIX: The else MUST be out here!
        else {
          throw Exception(responseData['error'] ?? 'Unknown database error');
        }

      } else {
        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Error fetching feedback fields: $e");

      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isLoading = false;
        });

        String errorMsg = e.toString();

        if (errorMsg.contains('Database error')) {
          showCustomDialog(
            context: context,
            title: 'Data Mismatch Error',
            message: 'Refresh the page to get the updated page',
          );
        } else if (errorMsg.contains('Server Error')) {
          showCustomDialog(
            context: context,
            title: 'Server Error',
            message: 'The server responded with an error status.',
          );
        } else {
          showCustomDialog(
            context: context,
            title: 'No Internet',
            message: 'Check Internet connectivity and network stability.',
          );
        }
      }
    }
  }


  // 🟢 Reusable Dialog Helper
  void showCustomDialog({
    required BuildContext context,
    required String title,
    required String message,
  }) {
    // Future.delayed protects against crashes if called during screen load
    Future.delayed(Duration.zero, () {
      if (!context.mounted) return;

      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Text(
              message,
              style: const TextStyle(fontSize: 15),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF1A3C6E),
                    backgroundColor: const Color(0xFF1A3C6E).withOpacity(0.05),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    )
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
    });
  }



  // --- Dynamic UI Helpers ---
  String _getTitleForField(String field) {
    // Fallback for any NEW columns added via MySQL later
    return field.split('_').map((word)
    {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ') + ' Satisfaction';
  }

  String _getDescriptionForField(String field) {
    return 'Please rate your satisfaction with $field service metric.'; // Fallback description
  }
  // --- Reusable Widget ---
  Widget buildFeedbackSlider({
    required String fieldKey,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          )
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const SizedBox(width: 12),
                  Text(
                    _getTitleForField(fieldKey),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A3C6E),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4F8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${value.toInt()}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A3C6E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _getDescriptionForField(fieldKey),
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: const Color(0xFF1A3C6E),
              inactiveTrackColor: Colors.grey.shade200,
              thumbColor: const Color(0xFF1A3C6E),
              overlayColor: const Color(0xFF1A3C6E).withOpacity(0.1),
              valueIndicatorColor: const Color(0xFF1A3C6E),
              // 👇 THIS FORCES THE TEARDROP/PADDLE SHAPE
              valueIndicatorShape: const PaddleSliderValueIndicatorShape(),
              showValueIndicator: ShowValueIndicator.always,
            ),
            child: Slider(
              value: value,
              min: 0,
              max: 100,
              divisions: 100,
              label: value.toInt().toString(),
              onChanged: onChanged,

            ),
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Lighter background to make white cards pop
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3C6E),
        foregroundColor: Colors.white,
        title: const Text('Satisfaction Dashboard', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        centerTitle: true,
        elevation: 0, // Removes shadow connecting to the header below
      ),
      // We only show the full-screen loader IF there's no local data at all.
      // Otherwise, the old data stays on screen instantly!
      body: _isLoading && _feedbackFields.isEmpty
          ? const Center(
        child: CircularProgressIndicator(color: Color(0xFF1A3C6E)),
      )
          : Column(
        children: [
          // 1. Top Header Component
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            decoration: const BoxDecoration(
              color: Color(0xFF1A3C6E),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overall Metric Score',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Live Analytics',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$_overallScore%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 2. Scrollable List of Sliders
          Expanded(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),  // IMPORTANT: AlwaysScrollableScrollPhysics ensures pull-down works even if there's only 1 slider
              padding: const EdgeInsets.all(16),
              children: [
                ..._feedbackFields.map((field) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: buildFeedbackSlider(
                      fieldKey: field,
                      value: feedbackValues[field] ?? 50.0,  // Added ?? 50.0 for safety
                      onChanged: (newValue) {
                        setState(() {
                          feedbackValues[field] = newValue;
                        });
                      },
                    ),
                  );
                }),

                const SizedBox(height: 8),
                // Submit Button
                SizedBox(
                  height: 52,
                  width: double.infinity, // Full width like screenshot
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitFeedback,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A3C6E),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: _isSubmitting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text(
                        'Submit Data Metrics',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)
                    ),
                  ),
                ),
                const SizedBox(height: 16), // Bottom padding
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// CHATBOT IMPLEMENTATION
// ==========================================
class ChatMessage {
  final String text;
  final bool isBot;
  ChatMessage({required this.text, required this.isBot});
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final List<ChatMessage> _messages = [];
  List<String> _options = [];
  bool _isLoading = false;
  bool _showOptions = false;

  // Track state level: 1 = Selecting Complaint Type, 2 = Selecting Title, 3 = Solved
  int _currentStep = 1;
  String _selectedComplaintType = "";


  final String _baseUrl = "http://$ipAddress/complaint_api/get_chatbot_data.php";

  @override
  void initState() {
    super.initState();
    _fetchChatbotComplaint();
  }

  // STEP 1: Fetch distinct complaint_types from phpMyAdmin
  Future<void> _fetchChatbotComplaint() async {
    setState(() {
      _isLoading = true;
      _showOptions = false;
      _messages.add(ChatMessage(text: "Hello! Loading available support modules...", isBot: true));
    });

    try {
      final response = await http.get(Uri.parse("$_baseUrl?action=get_types")).timeout(const Duration(seconds: 2));;
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        setState(() {
          _options = data.map((item) => item.toString()).toList();
          _isLoading = false;
          _showOptions = _options.isNotEmpty;
          _messages.add(ChatMessage(text: "Please select the category matching your issue:", isBot: true));
          _currentStep = 1;
        });
      } else {
        _showErrorBubble();
      }
    } catch (e) {
      _showErrorBubble();
    }
  }

  // STEP 2: Fetch specific issue titles matching the chosen type
  Future<void> _fetchTitles(String complaintType) async {
    setState(() {
      _isLoading = true;
      _showOptions = false;
    });

    try {
      final response = await http.get(Uri.parse("$_baseUrl?action=get_titles&type=${Uri.encodeComponent(complaintType)}")).timeout(const Duration(seconds: 2));
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        setState(() {
          _options = data.map((item) => item.toString()).toList();
          _isLoading = false;
          _showOptions = _options.isNotEmpty;
          _messages.add(ChatMessage(text: "Got it. Which of these specific symptoms are you experiencing?", isBot: true));
          _currentStep = 2;
        });
      } else {
        _showErrorBubble();
      }
    } catch (e) {
      _showErrorBubble();
    }
  }

  // STEP 3: Fetch the explicit solution matching the specific issue title
  Future<void> _fetchSolution(String title) async {
    setState(() {
      _isLoading = true;
      _showOptions = false;
    });

    try {
      final response = await http.get(Uri.parse("$_baseUrl?action=get_solution&title=${Uri.encodeComponent(title)}")).timeout(const Duration(seconds: 2));
      if (response.statusCode == 200) {
        Map<String, dynamic> data = json.decode(response.body);
        String solution = data['solution'] ?? "No resolution listed for this issue.";

        setState(() {
          _isLoading = false;
          _messages.add(ChatMessage(text: solution, isBot: true));
          _messages.add(ChatMessage(
              text: "Did this resolve your query? If not, feel free to head back and log a manual complaint.",
              isBot: true
          ));
          _currentStep = 3;
        });
      } else {
        _showErrorBubble();
      }
    } catch (e) {
      _showErrorBubble();
    }
  }

  void _handleOptionSelection(String selection) {
    setState(() {
      _messages.add(ChatMessage(text: selection, isBot: false));
    });

    if (_currentStep == 1) {
      _selectedComplaintType = selection;
      _fetchTitles(selection);
    } else if (_currentStep == 2) {
      _fetchSolution(selection);
    }
  }

  void _showErrorBubble() {
    setState(() {
      _isLoading = false;
      _messages.add(ChatMessage(text: "Unable to reach connection services. Check your server.", isBot: true));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Quick Support Assistant', style: TextStyle(fontSize: 16)),
        backgroundColor: const Color(0xFF1A3C6E),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _messages.clear();
              });
              _fetchChatbotComplaint();
            },
          )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) => _buildMessageBubble(_messages[index]),
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: CircularProgressIndicator(),
            ),
          if (_showOptions && !_isLoading)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))],
              ),
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _currentStep == 1 ? 'Select Issue Category:' : 'Select Specific Problem:',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 10,
                    children: _options.map((option) {
                      return InkWell(
                        onTap: () => _handleOptionSelection(option),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F4FF),
                            border: Border.all(color: const Color(0xFF1A3C6E).withOpacity(0.3)),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            option,
                            style: const TextStyle(color: Color(0xFF1A3C6E), fontSize: 14),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            )
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Align(
      alignment: message.isBot ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: message.isBot ? Colors.white : const Color(0xFF1A3C6E),
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomLeft: message.isBot ? const Radius.circular(4) : const Radius.circular(16),
            bottomRight: !message.isBot ? const Radius.circular(4) : const Radius.circular(16),
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
        ),
        child: Text(
          message.text,
          style: TextStyle(color: message.isBot ? Colors.black87 : Colors.white, fontSize: 15, height: 1.3),
        ),
      ),
    );
  }
}