// ============================================================
// PARTIE 1 – IMPORTS + NOTIFICATIONS + MODÈLES + ADAPTATEURS
// ============================================================
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

// ============================================================
// NOTIFICATIONS
// ============================================================
class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _notifications.initialize(settings);
  }

  static Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'main_channel',
      'Notifications principales',
      channelDescription: 'Notifications de la plateforme',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    await _notifications.show(
      DateTime.now().millisecond,
      title,
      body,
      details,
      payload: payload,
    );
  }

  static Future<void> scheduleNotification({
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'scheduled_channel',
      'Notifications planifiées',
      channelDescription: 'Rappels d\'événements',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    await _notifications.zonedSchedule(
      scheduledDate.millisecond,
      title,
      body,
      tz.TZDateTime.from(scheduledDate, tz.local),
      details,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidAllowWhileIdle: true,
    );
  }

  static Future<void> scheduleEventReminders({
    required String eventTitle,
    required DateTime eventDate,
    required String eventContent,
  }) async {
    await scheduleNotification(
      title: '📅 Rappel: $eventTitle (1 semaine)',
      body: eventContent,
      scheduledDate: eventDate.subtract(const Duration(days: 7)),
    );
    await scheduleNotification(
      title: '📅 Rappel: $eventTitle (3 jours)',
      body: eventContent,
      scheduledDate: eventDate.subtract(const Duration(days: 3)),
    );
    await scheduleNotification(
      title: '📅 Rappel: $eventTitle (Demain!)',
      body: eventContent,
      scheduledDate: eventDate.subtract(const Duration(days: 1)),
    );
    await scheduleNotification(
      title: '📅 $eventTitle commence dans 2h!',
      body: eventContent,
      scheduledDate: eventDate.subtract(const Duration(hours: 2)),
    );
  }
}

// ============================================================
// MODÈLES HIVE
// ============================================================
@HiveType(typeId: 0)
class Utilisateur {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String nom;
  @HiveField(2)
  final String prenom;
  @HiveField(3)
  final String photoPath;
  @HiveField(4)
  final String motDePasse;
  @HiveField(5)
  bool estApprouve;
  @HiveField(6)
  String role;
  @HiveField(7)
  List<String> ateliers;
  @HiveField(8)
  String? atelierResponsable;

  Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.photoPath,
    required this.motDePasse,
    this.estApprouve = false,
    this.role = 'user',
    this.ateliers = const [],
    this.atelierResponsable,
  });
}

@HiveType(typeId: 1)
class Message {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String userId;
  @HiveField(2)
  final String nom;
  @HiveField(3)
  final String prenom;
  @HiveField(4)
  final String contenu;
  @HiveField(5)
  final String type;
  @HiveField(6)
  final DateTime timestamp;
  @HiveField(7)
  final List<String> likes;

  Message({
    required this.id,
    required this.userId,
    required this.nom,
    required this.prenom,
    required this.contenu,
    this.type = 'text',
    required this.timestamp,
    this.likes = const [],
  });
}

@HiveType(typeId: 2)
class Atelier {
  @HiveField(0)
  final String nom;
  @HiveField(1)
  String responsableId;
  @HiveField(2)
  final List<String> membres;
  @HiveField(3)
  final List<String> archives;
  @HiveField(4)
  bool estValide;

  Atelier({
    required this.nom,
    this.responsableId = '',
    this.membres = const [],
    this.archives = const [],
    this.estValide = false,
  });
}

@HiveType(typeId: 3)
class Annonce {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String titre;
  @HiveField(2)
  String contenu;
  @HiveField(3)
  final DateTime dateEvenement;
  @HiveField(4)
  final String publiePar;
  @HiveField(5)
  bool actif;

  Annonce({
    required this.id,
    required this.titre,
    required this.contenu,
    required this.dateEvenement,
    required this.publiePar,
    this.actif = true,
  });
}

@HiveType(typeId: 4)
class MessagePrive {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String expediteurId;
  @HiveField(2)
  final String destinataireId;
  @HiveField(3)
  final String contenu;
  @HiveField(4)
  final String type;
  @HiveField(5)
  final DateTime timestamp;
  @HiveField(6)
  bool lu;

  MessagePrive({
    required this.id,
    required this.expediteurId,
    required this.destinataireId,
    required this.contenu,
    this.type = 'text',
    required this.timestamp,
    this.lu = false,
  });
}

@HiveType(typeId: 5)
class Transcription {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final String content;
  @HiveField(3)
  final String type;
  @HiveField(4)
  final String userId;
  @HiveField(5)
  final String atelierNom;
  @HiveField(6)
  final DateTime timestamp;

  Transcription({
    required this.id,
    required this.title,
    required this.content,
    required this.type,
    required this.userId,
    required this.atelierNom,
    required this.timestamp,
  });
}

// ============================================================
// ADAPTATEURS HIVE
// ============================================================
class UtilisateurAdapter extends TypeAdapter<Utilisateur> {
  @override
  final int typeId = 0;
  @override
  Utilisateur read(BinaryReader reader) => Utilisateur(
        id: reader.readString(),
        nom: reader.readString(),
        prenom: reader.readString(),
        photoPath: reader.readString(),
        motDePasse: reader.readString(),
        estApprouve: reader.readBool(),
        role: reader.readString(),
        ateliers: reader.readList().cast<String>(),
        atelierResponsable: reader.readString(),
      );
  @override
  void write(BinaryWriter writer, Utilisateur obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.nom);
    writer.writeString(obj.prenom);
    writer.writeString(obj.photoPath);
    writer.writeString(obj.motDePasse);
    writer.writeBool(obj.estApprouve);
    writer.writeString(obj.role);
    writer.writeList(obj.ateliers);
    writer.writeString(obj.atelierResponsable ?? '');
  }
}

class MessageAdapter extends TypeAdapter<Message> {
  @override
  final int typeId = 1;
  @override
  Message read(BinaryReader reader) => Message(
        id: reader.readString(),
        userId: reader.readString(),
        nom: reader.readString(),
        prenom: reader.readString(),
        contenu: reader.readString(),
        type: reader.readString(),
        timestamp: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
        likes: reader.readList().cast<String>(),
      );
  @override
  void write(BinaryWriter writer, Message obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.userId);
    writer.writeString(obj.nom);
    writer.writeString(obj.prenom);
    writer.writeString(obj.contenu);
    writer.writeString(obj.type);
    writer.writeInt(obj.timestamp.millisecondsSinceEpoch);
    writer.writeList(obj.likes);
  }
}

class AtelierAdapter extends TypeAdapter<Atelier> {
  @override
  final int typeId = 2;
  @override
  Atelier read(BinaryReader reader) => Atelier(
        nom: reader.readString(),
        responsableId: reader.readString(),
        membres: reader.readList().cast<String>(),
        archives: reader.readList().cast<String>(),
        estValide: reader.readBool(),
      );
  @override
  void write(BinaryWriter writer, Atelier obj) {
    writer.writeString(obj.nom);
    writer.writeString(obj.responsableId);
    writer.writeList(obj.membres);
    writer.writeList(obj.archives);
    writer.writeBool(obj.estValide);
  }
}

class AnnonceAdapter extends TypeAdapter<Annonce> {
  @override
  final int typeId = 3;
  @override
  Annonce read(BinaryReader reader) => Annonce(
        id: reader.readString(),
        titre: reader.readString(),
        contenu: reader.readString(),
        dateEvenement: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
        publiePar: reader.readString(),
        actif: reader.readBool(),
      );
  @override
  void write(BinaryWriter writer, Annonce obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.titre);
    writer.writeString(obj.contenu);
    writer.writeInt(obj.dateEvenement.millisecondsSinceEpoch);
    writer.writeString(obj.publiePar);
    writer.writeBool(obj.actif);
  }
}

class MessagePriveAdapter extends TypeAdapter<MessagePrive> {
  @override
  final int typeId = 4;
  @override
  MessagePrive read(BinaryReader reader) => MessagePrive(
        id: reader.readString(),
        expediteurId: reader.readString(),
        destinataireId: reader.readString(),
        contenu: reader.readString(),
        type: reader.readString(),
        timestamp: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
        lu: reader.readBool(),
      );
  @override
  void write(BinaryWriter writer, MessagePrive obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.expediteurId);
    writer.writeString(obj.destinataireId);
    writer.writeString(obj.contenu);
    writer.writeString(obj.type);
    writer.writeInt(obj.timestamp.millisecondsSinceEpoch);
    writer.writeBool(obj.lu);
  }
}

class TranscriptionAdapter extends TypeAdapter<Transcription> {
  @override
  final int typeId = 5;
  @override
  Transcription read(BinaryReader reader) => Transcription(
        id: reader.readString(),
        title: reader.readString(),
        content: reader.readString(),
        type: reader.readString(),
        userId: reader.readString(),
        atelierNom: reader.readString(),
        timestamp: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      );
  @override
  void write(BinaryWriter writer, Transcription obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.title);
    writer.writeString(obj.content);
    writer.writeString(obj.type);
    writer.writeString(obj.userId);
    writer.writeString(obj.atelierNom);
    writer.writeInt(obj.timestamp.millisecondsSinceEpoch);
  }
}
// ============================================================
// PARTIE 2 – IA + APPSERVICE + TRANSCRIPTIONSERVICE + CONFERENCESERVICE
// ============================================================

// ============================================================
// IA – RÉPONSES BIBLIQUES ET CONTEXTUELLES
// ============================================================
class IA {
  static final Map<String, String> _bible = {
    'amour':
        '1 Corinthiens 13:4-5 – L\'amour est patient, il est plein de bonté; il n\'est pas envieux, il ne se vante pas, il ne s\'enfle pas d\'orgueil, il ne fait rien de malhonnête, il ne cherche pas son intérêt, il ne s\'irrite pas, il ne soupçonne pas le mal.',
    'foi':
        'Hébreux 11:1 – La foi est une ferme assurance des choses qu\'on espère, une démonstration de celles qu\'on ne voit pas.',
    'espérance':
        'Jérémie 29:11 – Car je connais les projets que j\'ai formés sur vous, projets de paix et non de malheur, pour vous donner un avenir et de l\'espérance.',
    'sagesse':
        'Proverbes 9:10 – Le commencement de la sagesse, c\'est la crainte de l\'Éternel; et la science des saints, c\'est l\'intelligence.',
    'paix':
        'Jean 14:27 – Je vous laisse la paix, je vous donne ma paix. Je ne vous donne pas comme le monde donne. Que votre cœur ne se trouble pas, et ne s\'alarme pas.',
    'force':
        'Ésaïe 41:10 – Ne crains rien, car je suis avec toi; ne promène pas des regards inquiets, car je suis ton Dieu; je te fortifie, je viens à ton secours, je te soutiens de ma droite triomphante.',
    'patience':
        'Romains 12:12 – Réjouissez-vous dans l\'espérance. Soyez patients dans l\'affliction. Persévérez dans la prière.',
    'grâce':
        'Éphésiens 2:8-9 – C\'est par la grâce que vous êtes sauvés, par le moyen de la foi. Et cela ne vient pas de vous, c\'est le don de Dieu. Ce n\'est point par les œuvres, afin que personne ne se glorifie.',
    'justice':
        'Michée 6:8 – On t\'a fait connaître, ô homme, ce qui est bien; et ce que l\'Éternel demande de toi, c\'est que tu pratiques la justice, que tu aimes la miséricorde, et que tu marches humblement avec ton Dieu.',
    'prière':
        'Philippiens 4:6 – Ne vous inquiétez de rien; mais en toutes choses, par la prière et la supplication, avec des actions de grâces, faites connaître vos demandes à Dieu.',
    'confiance':
        'Psaumes 20:8 – Les uns se confient aux chars, les autres aux chevaux; nous, nous invoquons le nom de l\'Éternel, notre Dieu.',
    'unité':
        'Psaumes 133:1 – Voici, oh! qu\'il est agréable, qu\'il est doux pour des frères de demeurer ensemble!',
  };

  static final List<String> _contexte = [];

  static void addToContext(String info) {
    _contexte.add(info);
    if (_contexte.length > 50) _contexte.removeAt(0);
  }

  static Future<String> ask(
      String question, String userId, List<String> userAteliers) async {
    await Future.delayed(const Duration(seconds: 1));
    final lowerQ = question.toLowerCase();

    // Vérifier l'accès aux ateliers
    for (String atelier in [
      'communication',
      'artiste',
      'stratege',
      'protocole'
    ]) {
      if (lowerQ.contains(atelier) && !userAteliers.contains(atelier)) {
        return "📖 *Proverbes 25:27* – Il n'est pas bon de manger beaucoup de miel…\n\n🙏 Je ne peux pas vous donner d'informations sur l'atelier **$atelier**, car vous n'en faites pas partie.";
      }
    }

    // Chercher dans la Bible
    for (String key in _bible.keys) {
      if (lowerQ.contains(key)) {
        return "📖 *Voici ce que dit la Parole de Dieu :*\n\n${_bible[key]}\n\n💡 Puisse cette parole vous éclairer.";
      }
    }

    // Chercher dans le contexte
    for (String info in _contexte) {
      if (lowerQ.contains(info.split(':')[0].toLowerCase())) {
        return "📋 *D'après ce qui a été partagé dans le groupe :*\n\n$info";
      }
    }

    // Réponse par défaut
    return "📖 *Proverbes 3:5-6* – Confie-toi en l’Éternel de tout ton cœur…\n\n🙏 La sagesse divine est au-dessus de tout.\n\n💡 Si vous avez besoin d’une réponse technique, précisez votre demande.";
  }
}

// ============================================================
// APP SERVICE – STOCKAGE ET LOGIQUE
// ============================================================
class AppService {
  static late Box<Utilisateur> userBox;
  static late Box<Message> messageBox;
  static late Box<Atelier> atelierBox;
  static late Box<Annonce> annonceBox;
  static late Box<MessagePrive> messagePriveBox;
  static late Box<Transcription> transcriptionBox;
  static late Box settingsBox;

  static Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(UtilisateurAdapter());
    Hive.registerAdapter(MessageAdapter());
    Hive.registerAdapter(AtelierAdapter());
    Hive.registerAdapter(AnnonceAdapter());
    Hive.registerAdapter(MessagePriveAdapter());
    Hive.registerAdapter(TranscriptionAdapter());

    userBox = await Hive.openBox<Utilisateur>('utilisateurs');
    messageBox = await Hive.openBox<Message>('messages');
    atelierBox = await Hive.openBox<Atelier>('ateliers');
    annonceBox = await Hive.openBox<Annonce>('annonces');
    messagePriveBox = await Hive.openBox<MessagePrive>('messages_prives');
    transcriptionBox = await Hive.openBox<Transcription>('transcriptions');
    settingsBox = await Hive.openBox('settings');

    for (String nom in ['Communication', 'Artiste', 'Stratège', 'Protocole']) {
      if (!atelierBox.containsKey(nom)) {
        await atelierBox.put(nom, Atelier(nom: nom));
      }
    }

    if (!userBox.containsKey('superadmin_001')) {
      final superAdmin = Utilisateur(
        id: 'superadmin_001',
        nom: 'Super',
        prenom: 'Admin',
        photoPath: '',
        motDePasse: 'abjde234',
        estApprouve: true,
        role: 'superadmin',
        ateliers: [],
      );
      await userBox.put('superadmin_001', superAdmin);
    }

    if (!userBox.containsKey('admin_simple_001')) {
      final adminSimple = Utilisateur(
        id: 'admin_simple_001',
        nom: 'Admin',
        prenom: 'Simple',
        photoPath: '',
        motDePasse: 'jdk345',
        estApprouve: true,
        role: 'admin',
        ateliers: [],
      );
      await userBox.put('admin_simple_001', adminSimple);
    }
  }

  static List<Utilisateur> getUsers() => userBox.values.toList();
  static Utilisateur? getUser(String id) => userBox.get(id);
  static Future<void> addUser(Utilisateur user) => userBox.put(user.id, user);
  static Future<void> updateUser(Utilisateur user) =>
      userBox.put(user.id, user);
  static Future<void> approveUser(String userId) async {
    final user = getUser(userId);
    if (user != null) {
      user.estApprouve = true;
      user.role = 'user';
      await userBox.put(userId, user);
    }
  }

  static List<Message> getMessages() {
    final list = messageBox.values.toList();
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  static Future<void> addMessage(Message message) =>
      messageBox.put(message.id, message);
  static Future<void> likeMessage(String messageId, String userId) async {
    final message = messageBox.get(messageId);
    if (message != null && !message.likes.contains(userId)) {
      message.likes.add(userId);
      await messageBox.put(messageId, message);
    }
  }

  static List<Atelier> getAteliers() => atelierBox.values.toList();
  static Atelier? getAtelier(String nom) => atelierBox.get(nom);
  static Future<void> updateAtelier(Atelier atelier) =>
      atelierBox.put(atelier.nom, atelier);
  static Future<void> addMemberToAtelier(
      String atelierNom, String userId) async {
    final atelier = getAtelier(atelierNom);
    if (atelier != null && !atelier.membres.contains(userId)) {
      atelier.membres.add(userId);
      await atelierBox.put(atelierNom, atelier);
    }
  }

  static Future<void> removeMemberFromAtelier(
      String atelierNom, String userId) async {
    final atelier = getAtelier(atelierNom);
    if (atelier != null) {
      atelier.membres.remove(userId);
      await atelierBox.put(atelierNom, atelier);
    }
  }

  static Future<void> addArchiveToAtelier(
      String atelierNom, String archivePath) async {
    final atelier = getAtelier(atelierNom);
    if (atelier != null) {
      atelier.archives.add(archivePath);
      await atelierBox.put(atelierNom, atelier);
    }
  }

  static List<Annonce> getAnnonces() => annonceBox.values.toList();
  static Future<void> addAnnonce(Annonce annonce) =>
      annonceBox.put(annonce.id, annonce);
  static Future<void> updateAnnonce(Annonce annonce) =>
      annonceBox.put(annonce.id, annonce);
  static Future<void> deleteAnnonce(String id) => annonceBox.delete(id);

  static Future<void> setAtelierResponsable(
      String atelierNom, String userId) async {
    final atelier = getAtelier(atelierNom);
    final user = getUser(userId);
    if (atelier != null && user != null) {
      atelier.responsableId = userId;
      atelier.estValide = true;
      user.role = 'responsable_atelier';
      user.atelierResponsable = atelierNom;
      await atelierBox.put(atelierNom, atelier);
      await userBox.put(userId, user);
    }
  }

  static List<MessagePrive> getMessagesPrives(String userId1, String userId2) {
    final list = messagePriveBox.values
        .where((m) =>
            (m.expediteurId == userId1 && m.destinataireId == userId2) ||
            (m.expediteurId == userId2 && m.destinataireId == userId1))
        .toList();
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  static Future<void> addMessagePrive(MessagePrive message) =>
      messagePriveBox.put(message.id, message);

  static List<Transcription> getTranscriptionsForAtelier(String atelierNom) {
    return transcriptionBox.values
        .where((t) => t.atelierNom == atelierNom)
        .toList();
  }

  static Future<void> addTranscription(Transcription transcription) =>
      transcriptionBox.put(transcription.id, transcription);

  // ===== PRÉFÉRENCES =====
  static String getFontFamily(String userId) =>
      settingsBox.get('${userId}_font') ?? 'System';
  static Color getTextColor(String userId) {
    final hex = settingsBox.get('${userId}_color') as String?;
    if (hex != null) {
      try {
        return Color(int.parse('0xFF$hex'));
      } catch (_) {
        return Colors.black;
      }
    }
    return Colors.black;
  }

  static void setFontFamily(String userId, String font) =>
      settingsBox.put('${userId}_font', font);
  static void setTextColor(String userId, String hex) =>
      settingsBox.put('${userId}_color', hex);
  static bool getReadReceipts(String userId) =>
      settingsBox.get('${userId}_receipts') ?? true;
  static void setReadReceipts(String userId, bool value) =>
      settingsBox.put('${userId}_receipts', value);
  static bool getDarkMode(String userId) =>
      settingsBox.get('${userId}_darkMode') ?? false;
  static void setDarkMode(String userId, bool value) =>
      settingsBox.put('${userId}_darkMode', value);
  static double getFontSize(String userId) =>
      settingsBox.get('${userId}_fontSize') ?? 16.0;
  static void setFontSize(String userId, double size) =>
      settingsBox.put('${userId}_fontSize', size);
  static String getChatBackground(String userId) =>
      settingsBox.get('${userId}_chatBg') ?? 'default';
  static void setChatBackground(String userId, String bg) =>
      settingsBox.put('${userId}_chatBg', bg);
}

// ============================================================
// TRANSCRIPTION SERVICE
// ============================================================
class TranscriptionService {
  static final Map<String, List<String>> _contextKeywords = {
    'communication': [
      'Techniques de communication',
      'Écoute active',
      'Gestion des conflits'
    ],
    'artiste': [
      'Création artistique',
      'Expression créative',
      'Projets collaboratifs'
    ],
    'stratege': ['Planification stratégique', 'Analyse', 'Prise de décision'],
    'protocole': ['Procédures', 'Organisation', 'Événements protocolaires'],
  };

  static String transcribeCallRealtime(
      {required String speakerName,
      required String audioChunk,
      required List<String> userAteliers}) {
    String lowerText = audioChunk.toLowerCase();
    List<String> parts = [];
    for (String a in userAteliers) {
      if (lowerText.contains(a.toLowerCase())) {
        final keywords =
            _contextKeywords[a.toLowerCase()] ?? ['Discussion générale'];
        parts.add(
            '🎯 ${keywords[DateTime.now().millisecond % keywords.length]}');
        break;
      }
    }
    if (lowerText.contains('?') || lowerText.contains('pourquoi')) {
      parts.add('❓ Question de $speakerName');
    } else if (lowerText.contains('merci') || lowerText.contains('bravo')) {
      parts.add('👏 Feedback positif');
    } else if (lowerText.contains('problème') ||
        lowerText.contains('difficile')) {
      parts.add('⚠️ Point de difficulté');
    }
    if (parts.isEmpty) {
      final generic = [
        '🗣️ Échange constructif',
        '📝 Discussion en cours',
        '💬 Dialogue enrichissant'
      ];
      parts.add(generic[DateTime.now().millisecond % generic.length]);
    }
    return parts.join(' • ');
  }

  static Future<String> transcribeArchiveVideo(
      {required String videoName, required String uploadedBy}) async {
    await Future.delayed(const Duration(seconds: 2));
    return '📹 *TRANSCRIPTION*\n📌 Fichier: $videoName\n👤 Publié par: $uploadedBy\n📅 ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}\n\n🎙️ Résumé: Cette vidéo présente une session de travail collaborative.';
  }
}

// ============================================================
// CONFERENCE SERVICE
// ============================================================
class ConferenceService {
  static final Map<String, List<String>> _activeConferences = {};

  static Future<String> createConference(
      {required String creatorId, required String conferenceName}) async {
    final confId = 'conf_${DateTime.now().millisecondsSinceEpoch}';
    _activeConferences[confId] = [creatorId];
    await NotificationService.showNotification(
        title: '📹 Appel de groupe créé', body: '$conferenceName a été créé');
    return confId;
  }

  static Future<bool> joinConference(
      {required String conferenceId, required String userId}) async {
    if (!_activeConferences.containsKey(conferenceId)) return false;
    final participants = _activeConferences[conferenceId]!;
    if (!participants.contains(userId)) {
      participants.add(userId);
      _activeConferences[conferenceId] = participants;
      for (var p in participants) {
        if (p != userId) {
          await NotificationService.showNotification(
              title: '👤 Nouveau participant',
              body:
                  '${AppService.getUser(userId)?.prenom} a rejoint la conférence');
        }
      }
    }
    return true;
  }

  static Future<void> leaveConference(
      {required String conferenceId, required String userId}) async {
    if (_activeConferences.containsKey(conferenceId)) {
      final participants = _activeConferences[conferenceId]!;
      participants.remove(userId);
      if (participants.isEmpty) {
        _activeConferences.remove(conferenceId);
      } else {
        _activeConferences[conferenceId] = participants;
      }
    }
  }

  static List<String> getParticipants(String conferenceId) {
    return _activeConferences[conferenceId] ?? [];
  }
}
// ============================================================
// PARTIE 3 – MAIN + MONAPP + AUTHGATE + LOGINSCREEN + REGISTERSCREEN
// ============================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  await AppService.init();
  runApp(const MonApp());
}

class MonApp extends StatelessWidget {
  const MonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Entre Nous Jeunes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Utilisateur? _currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  void _checkAuth() {
    _isLoading = false;
    setState(() {});
  }

  void _login(Utilisateur user) {
    setState(() {
      _currentUser = user;
    });
  }

  void _logout() {
    setState(() {
      _currentUser = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_currentUser != null) {
      return HomeScreen(user: _currentUser!, onLogout: _logout);
    }
    return LoginScreen(onLogin: _login);
  }
}

class LoginScreen extends StatefulWidget {
  final Function(Utilisateur) onLogin;
  const LoginScreen({super.key, required this.onLogin});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isAdminMode = false;

  void _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      _showSnackbar('Veuillez remplir tous les champs');
      return;
    }

    if (_isAdminMode) {
      if (password == 'abjde234') {
        final superAdmin = AppService.getUser('superadmin_001');
        if (superAdmin != null) {
          widget.onLogin(superAdmin);
          await NotificationService.showNotification(
              title: '👑 Bienvenue Super Admin',
              body: 'Vous êtes connecté avec les pleins pouvoirs.');
          return;
        }
      } else if (password == 'jdk345') {
        final adminSimple = AppService.getUser('admin_simple_001');
        if (adminSimple != null) {
          widget.onLogin(adminSimple);
          await NotificationService.showNotification(
              title: '🛡️ Bienvenue Admin',
              body: 'Vous êtes connecté en tant qu\'administrateur.');
          return;
        }
      }
      _showSnackbar('Mot de passe administrateur incorrect');
      return;
    }

    final users = AppService.getUsers();
    Utilisateur? foundUser;
    for (var user in users) {
      if (user.role != 'superadmin' && user.role != 'admin') {
        final nomComplet = '${user.prenom}${user.nom}'.toLowerCase();
        if (nomComplet == email.toLowerCase().replaceAll(' ', '')) {
          if (user.motDePasse == password) {
            foundUser = user;
            break;
          }
        }
      }
    }

    if (foundUser == null) {
      _showSnackbar('Identifiants incorrects');
      return;
    }
    if (!foundUser.estApprouve) {
      _showSnackbar('Votre compte est en attente de validation');
      return;
    }
    widget.onLogin(foundUser);
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade900,
              Colors.purple.shade700,
              Colors.indigo.shade900
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  child: const Icon(Icons.people_alt,
                      size: 80, color: Colors.white),
                ),
                const SizedBox(height: 16),
                const Text('Entre Nous Jeunes',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 8),
                const Text('Plateforme de partage',
                    style: TextStyle(fontSize: 16, color: Colors.white70)),
                const SizedBox(height: 32),
                Card(
                  elevation: 20,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            labelText: _isAdminMode
                                ? 'Nom d\'utilisateur'
                                : 'Nom complet',
                            prefixIcon: const Icon(Icons.person),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: 'Mot de passe',
                            prefixIcon: const Icon(Icons.lock),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Checkbox(
                              value: _isAdminMode,
                              onChanged: (value) =>
                                  setState(() => _isAdminMode = value!),
                            ),
                            const Text('Mode Administrateur'),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _handleLogin,
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              backgroundColor: Colors.blue.shade700,
                            ),
                            child: const Text('Se connecter',
                                style: TextStyle(
                                    fontSize: 16, color: Colors.white)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const RegisterScreen())),
                          child: const Text('Créer un compte'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  String? _photoPath;
  bool _isLoading = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) setState(() => _photoPath = pickedFile.path);
  }

  void _register() async {
    if (_nomController.text.trim().isEmpty ||
        _prenomController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      _showSnackbar('Veuillez remplir tous les champs');
      return;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnackbar('Les mots de passe ne correspondent pas');
      return;
    }
    setState(() => _isLoading = true);
    final newUser = Utilisateur(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      nom: _nomController.text.trim(),
      prenom: _prenomController.text.trim(),
      photoPath: _photoPath ?? '',
      motDePasse: _passwordController.text.trim(),
      estApprouve: false,
      role: 'pending',
      ateliers: [],
    );
    await AppService.addUser(newUser);
    setState(() => _isLoading = false);
    await NotificationService.showNotification(
      title: '📝 Inscription en attente',
      body: '${newUser.prenom} ${newUser.nom} attend votre validation.',
    );
    _showSnackbar('Inscription réussie ! En attente de validation.');
    Navigator.pop(context);
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inscription')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundImage: _photoPath != null
                        ? FileImage(File(_photoPath!))
                        : null,
                    child: _photoPath == null
                        ? const Icon(Icons.camera_alt, size: 40)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                          color: Colors.blue, shape: BoxShape.circle),
                      child:
                          const Icon(Icons.edit, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nomController,
              decoration: InputDecoration(
                labelText: 'Nom',
                prefixIcon: const Icon(Icons.person),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _prenomController,
              decoration: InputDecoration(
                labelText: 'Prénom',
                prefixIcon: const Icon(Icons.person_outline),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Mot de passe',
                prefixIcon: const Icon(Icons.lock),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Confirmer le mot de passe',
                prefixIcon: const Icon(Icons.lock_outline),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _register,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('S\'inscrire', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// ============================================================
// PARTIE 4 – HOME + CONTACTS + CHAT GLOBAL + CHAT PRIVÉ
// ============================================================

// ============================================================
// HOME SCREEN
// ============================================================
class HomeScreen extends StatefulWidget {
  final Utilisateur user;
  final VoidCallback onLogout;
  const HomeScreen({super.key, required this.user, required this.onLogout});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      ContactsScreen(currentUser: widget.user),
      AtelierScreen(user: widget.user),
      AnnoncesScreen(user: widget.user),
      IAScreen(user: widget.user),
      ProfileScreen(user: widget.user, onLogout: widget.onLogout),
    ];

    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [Colors.blue.shade900, Colors.purple.shade700]),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: widget.user.photoPath.isNotEmpty
                        ? FileImage(File(widget.user.photoPath))
                        : const AssetImage('assets/images/avatar_default.jpeg')
                            as ImageProvider,
                  ),
                  const SizedBox(height: 8),
                  Text('${widget.user.prenom} ${widget.user.nom}',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 18)),
                  Text(widget.user.role,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            ListTile(
                leading: const Icon(Icons.people),
                title: const Text('Contacts'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 0);
                }),
            ListTile(
                leading: const Icon(Icons.group),
                title: const Text('Ateliers'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 1);
                }),
            ListTile(
                leading: const Icon(Icons.announcement),
                title: const Text('Annonces'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 2);
                }),
            ListTile(
                leading: const Icon(Icons.psychology),
                title: const Text('IA'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 3);
                }),
            ListTile(
                leading: const Icon(Icons.person),
                title: const Text('Profil'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 4);
                }),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.chat_bubble, color: Colors.blue),
              title: const Text('Chat global'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ChatGlobalScreen(user: widget.user)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder, color: Colors.orange),
              title: const Text('📁 Archives générales'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            GeneralArchivesScreen(user: widget.user)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: Colors.blue),
              title: const Text('⚙️ Paramètres'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SettingsScreen(user: widget.user)));
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Déconnexion',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                widget.onLogout();
              },
            ),
          ],
        ),
      ),
      appBar: AppBar(
          title: const Text('Entre Nous Jeunes'),
          backgroundColor: Colors.blue.shade900),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Contacts'),
          BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Ateliers'),
          BottomNavigationBarItem(
              icon: Icon(Icons.announcement), label: 'Annonces'),
          BottomNavigationBarItem(icon: Icon(Icons.psychology), label: 'IA'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

// ============================================================
// CONTACTS SCREEN
// ============================================================
class ContactsScreen extends StatelessWidget {
  final Utilisateur currentUser;
  const ContactsScreen({super.key, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('👥 Jeunes'),
        backgroundColor: Colors.blue.shade900,
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble),
            onPressed: () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ChatGlobalScreen(user: currentUser)));
            },
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: AppService.userBox.listenable(),
        builder: (context, Box<Utilisateur> box, _) {
          final users = AppService.getUsers()
              .where((u) =>
                  u.estApprouve &&
                  u.id != currentUser.id &&
                  u.role != 'superadmin' &&
                  u.role != 'admin')
              .toList();

          if (users.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/empty_contacts.jpeg',
                      width: 120, height: 120),
                  const SizedBox(height: 16),
                  const Text('Aucun jeune pour le moment',
                      style: TextStyle(fontSize: 18, color: Colors.grey)),
                  const SizedBox(height: 8),
                  const Text('Invitez vos amis à rejoindre la plateforme !',
                      style: TextStyle(fontSize: 14, color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 28,
                    backgroundImage: user.photoPath.isNotEmpty
                        ? FileImage(File(user.photoPath))
                        : const AssetImage('assets/images/avatar_default.jpeg')
                            as ImageProvider,
                  ),
                  title: Text('${user.prenom} ${user.nom}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    user.ateliers.isEmpty
                        ? 'Aucun atelier'
                        : 'Ateliers : ${user.ateliers.join(', ')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PrivateChatScreen(
                          currentUser: currentUser,
                          otherUser: user,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ============================================================
// CHAT GLOBAL SCREEN
// ============================================================
class ChatGlobalScreen extends StatefulWidget {
  final Utilisateur user;
  const ChatGlobalScreen({super.key, required this.user});

  @override
  State<ChatGlobalScreen> createState() => _ChatGlobalScreenState();
}

class _ChatGlobalScreenState extends State<ChatGlobalScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _stickers = [
    {'emoji': '😊', 'label': 'Sourire'},
    {'emoji': '😂', 'label': 'Rire'},
    {'emoji': '❤️', 'label': 'Amour'},
    {'emoji': '🤗', 'label': 'Câlin'},
    {'emoji': '😎', 'label': 'Cool'},
    {'emoji': '🥳', 'label': 'Fête'},
    {'emoji': '🤔', 'label': 'Réflexion'},
    {'emoji': '😅', 'label': 'Gêné'},
    {'emoji': '😘', 'label': 'Bisou'},
    {'emoji': '🥰', 'label': 'Tendre'},
    {'emoji': '😇', 'label': 'Ange'},
    {'emoji': '😈', 'label': 'Diable'},
    {'emoji': '🤩', 'label': 'Étoiles'},
    {'emoji': '🤪', 'label': 'Fou'},
    {'emoji': '😜', 'label': 'Clin d\'œil'},
    {'emoji': '🐶', 'label': 'Chien'},
    {'emoji': '🐱', 'label': 'Chat'},
    {'emoji': '🐼', 'label': 'Panda'},
    {'emoji': '🦁', 'label': 'Lion'},
    {'emoji': '🍕', 'label': 'Pizza'},
    {'emoji': '🍔', 'label': 'Burger'},
    {'emoji': '🎮', 'label': 'Jeux'},
    {'emoji': '🎵', 'label': 'Musique'},
    {'emoji': '⭐', 'label': 'Étoile'},
    {'emoji': '🔥', 'label': 'Feu'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💬 Chat global'),
        backgroundColor: Colors.blue.shade900,
        actions: [
          IconButton(
              icon: const Icon(Icons.emoji_emotions),
              onPressed: _showStickerPicker),
          IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => setState(() {})),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(AppService.getChatBackground(widget.user.id) ==
                    'default'
                ? 'assets/images/chat_bg.jpeg'
                : 'assets/images/chat_bg_${AppService.getChatBackground(widget.user.id)}.jpeg'),
            fit: BoxFit.cover,
            opacity: 0.15,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: AppService.messageBox.listenable(),
                builder: (context, Box<Message> box, _) {
                  final messages = AppService.getMessages();
                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset('assets/images/empty_chat.jpeg',
                              width: 120, height: 120),
                          const SizedBox(height: 16),
                          const Text('Aucun message. Soyez le premier à écrire !',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(8),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages.reversed.toList()[index];
                      final isMine = msg.userId == widget.user.id;
                      return _buildMessageItem(msg, isMine);
                    },
                  );
                },
              ),
            ),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageItem(Message msg, bool isMine) {
    final sender = AppService.getUser(msg.userId);
    final fontFamily =
        sender != null ? AppService.getFontFamily(sender.id) : 'System';
    final textColor =
        sender != null ? AppService.getTextColor(sender.id) : Colors.black;
    final fontSize = sender != null ? AppService.getFontSize(sender.id) : 16.0;
    final isCurrentUser = msg.userId == widget.user.id;
    final displayFont =
        isCurrentUser ? AppService.getFontFamily(widget.user.id) : fontFamily;
    final displayColor =
        isCurrentUser ? AppService.getTextColor(widget.user.id) : textColor;
    final displaySize =
        isCurrentUser ? AppService.getFontSize(widget.user.id) : fontSize;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CircleAvatar(
                radius: 16,
                backgroundImage: sender?.photoPath.isNotEmpty == true
                    ? FileImage(File(sender!.photoPath))
                    : const AssetImage('assets/images/avatar_default.jpeg')
                        as ImageProvider,
              ),
            ),
          Flexible(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isMine ? Colors.blue.shade100 : Colors.grey.shade200,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: isMine
                      ? const Radius.circular(16)
                      : const Radius.circular(4),
                  bottomRight: isMine
                      ? const Radius.circular(4)
                      : const Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMine)
                    Text('${sender?.prenom ?? ''} ${sender?.nom ?? ''}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.grey)),
                  const SizedBox(height: 4),
                  msg.type == 'sticker'
                      ? Text(msg.contenu, style: const TextStyle(fontSize: 40))
                      : msg.type == 'image'
                          ? _buildImageMessage(msg.contenu)
                          : msg.type == 'video'
                              ? _buildVideoMessage(msg.contenu)
                              : msg.type == 'gif'
                                  ? _buildGifMessage(msg.contenu)
                                  : Text(msg.contenu,
                                      style: TextStyle(
                                          fontFamily: displayFont == 'System'
                                              ? null
                                              : displayFont,
                                          color: displayColor,
                                          fontSize: displaySize)),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                          '${msg.timestamp.hour}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                              fontSize: 10, color: Colors.grey)),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () =>
                            AppService.likeMessage(msg.id, widget.user.id),
                        child: Row(
                          children: [
                            const Icon(Icons.favorite,
                                size: 14, color: Colors.red),
                            Text(' ${msg.likes.length}',
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isMine)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: CircleAvatar(
                radius: 16,
                backgroundImage: widget.user.photoPath.isNotEmpty
                    ? FileImage(File(widget.user.photoPath))
                    : const AssetImage('assets/images/avatar_default.jpeg')
                        as ImageProvider,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageMessage(String path) => GestureDetector(
        onTap: () => _showMediaPreview(context, path, 'image'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(File(path),
              height: 200,
              width: 200,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image, size: 50, color: Colors.grey)),
        ),
      );
  Widget _buildVideoMessage(String path) => GestureDetector(
        onTap: () => _showMediaPreview(context, path, 'video'),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                    height: 200,
                    width: 200,
                    color: Colors.black,
                    child: const Icon(Icons.videocam,
                        size: 50, color: Colors.white))),
            const Icon(Icons.play_circle_filled, size: 50, color: Colors.white),
          ],
        ),
      );
  Widget _buildGifMessage(String path) => GestureDetector(
        onTap: () => _showMediaPreview(context, path, 'gif'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(File(path),
              height: 200,
              width: 200,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image, size: 50, color: Colors.grey)),
        ),
      );

  void _showMediaPreview(BuildContext context, String path, String type) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: Colors.black, borderRadius: BorderRadius.circular(12)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: type == 'video'
                    ? const Center(
                        child: Text('🎬 Lecteur vidéo (à implémenter)',
                            style: TextStyle(color: Colors.white)))
                    : Image.file(File(path),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image,
                            size: 80,
                            color: Colors.grey)),
              ),
              const SizedBox(height: 8),
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Fermer',
                      style: TextStyle(color: Colors.white))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.grey.shade100, boxShadow: const [
        BoxShadow(
            offset: Offset(0, -2), blurRadius: 4, color: Colors.black12)
      ]),
      child: Row(
        children: [
          IconButton(
              icon: const Icon(Icons.image, color: Colors.green),
              onPressed: _sendImage,
              tooltip: 'Image'),
          IconButton(
              icon: const Icon(Icons.videocam, color: Colors.orange),
              onPressed: _sendVideo,
              tooltip: 'Vidéo'),
          IconButton(
              icon: const Icon(Icons.gif_box, color: Colors.purple),
              onPressed: _sendGif,
              tooltip: 'GIF'),
          IconButton(
              icon: const Icon(Icons.emoji_emotions, color: Colors.blue),
              onPressed: _showStickerPicker,
              tooltip: 'Sticker'),
          IconButton(
              icon: const Icon(Icons.mic, color: Colors.red),
              onPressed: _showRecordingDialog,
              tooltip: 'Audio'),
          Expanded(
              child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                      hintText: 'Écrire un message...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12)),
                  onSubmitted: (_) => _sendMessage())),
          IconButton(
              icon: const Icon(Icons.send, color: Colors.blue),
              onPressed: _sendMessage),
        ],
      ),
    );
  }

  void _sendMessage({String? sticker}) {
    final content = sticker ?? _messageController.text.trim();
    if (content.isEmpty) return;
    final msg = Message(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        userId: widget.user.id,
        nom: widget.user.nom,
        prenom: widget.user.prenom,
        contenu: content,
        type: sticker != null ? 'sticker' : 'text',
        timestamp: DateTime.now(),
        likes: const []);
    AppService.addMessage(msg);
    IA.addToContext('${widget.user.prenom}: $content');
    NotificationService.showNotification(
        title: '💬 Nouveau message',
        body: '${widget.user.prenom} ${widget.user.nom}: $content');
    _messageController.clear();
    setState(() {});
  }

  Future<void> _sendImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final msg = Message(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          userId: widget.user.id,
          nom: widget.user.nom,
          prenom: widget.user.prenom,
          contenu: pickedFile.path,
          type: 'image',
          timestamp: DateTime.now(),
          likes: const []);
      AppService.addMessage(msg);
      setState(() {});
    }
  }

  Future<void> _sendVideo() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickVideo(source: ImageSource.gallery);
    if (pickedFile != null) {
      final msg = Message(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          userId: widget.user.id,
          nom: widget.user.nom,
          prenom: widget.user.prenom,
          contenu: pickedFile.path,
          type: 'video',
          timestamp: DateTime.now(),
          likes: const []);
      AppService.addMessage(msg);
      setState(() {});
    }
  }

  Future<void> _sendGif() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null &&
        (pickedFile.path.endsWith('.gif') ||
            pickedFile.path.endsWith('.webp'))) {
      final msg = Message(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          userId: widget.user.id,
          nom: widget.user.nom,
          prenom: widget.user.prenom,
          contenu: pickedFile.path,
          type: 'gif',
          timestamp: DateTime.now(),
          likes: const []);
      AppService.addMessage(msg);
      setState(() {});
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Veuillez sélectionner un fichier GIF ou WEBP')));
    }
  }

  void _showRecordingDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          bool isRecording = false;
          return AlertDialog(
            title: const Text('🎙️ Message vocal'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isRecording
                        ? Colors.red.shade100
                        : Colors.grey.shade200,
                    shape: BoxShape.circle,
                    boxShadow: isRecording
                        ? [
                            BoxShadow(
                                color: Colors.red.withValues(alpha: 0.4),
                                blurRadius: 20,
                                spreadRadius: 5)
                          ]
                        : [],
                  ),
                  child: IconButton(
                    icon: Icon(isRecording ? Icons.stop : Icons.mic,
                        color: isRecording ? Colors.red : Colors.grey.shade700,
                        size: 40),
                    onPressed: () {
                      setState(() => isRecording = !isRecording);
                      if (!isRecording) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('⏹️ Enregistrement terminé'),
                                duration: Duration(seconds: 1)));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                    isRecording
                        ? '🔴 Enregistrement en cours...'
                        : 'Appuyez pour enregistrer',
                    style: TextStyle(
                        color: isRecording ? Colors.red : Colors.grey,
                        fontWeight:
                            isRecording ? FontWeight.bold : FontWeight.normal)),
                const SizedBox(height: 8),
                if (isRecording)
                  const LinearProgressIndicator(
                      color: Colors.red, backgroundColor: Colors.red),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler')),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _sendVoiceMessage();
                },
                icon: const Icon(Icons.send),
                label: const Text('Envoyer'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700),
              ),
            ],
          );
        },
      ),
    );
  }

  void _sendVoiceMessage() {
    final msg = Message(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        userId: widget.user.id,
        nom: widget.user.nom,
        prenom: widget.user.prenom,
        contenu: '🎤 Message vocal (transcription par IA)',
        type: 'audio',
        timestamp: DateTime.now(),
        likes: const []);
    AppService.addMessage(msg);
    IA.addToContext('${widget.user.prenom}: a envoyé un message vocal');
    NotificationService.showNotification(
        title: '🎤 Nouveau message vocal',
        body: '${widget.user.prenom} ${widget.user.nom} a envoyé un audio');
    setState(() {});
  }

  void _showStickerPicker() {
    final categories = {
      '😊 Émotions': _stickers
          .where((s) => [
                'Sourire',
                'Rire',
                'Amour',
                'Câlin',
                'Cool',
                'Fête',
                'Réflexion',
                'Gêné',
                'Bisou',
                'Tendre',
                'Ange',
                'Diable',
                'Étoiles',
                'Fou',
                'Clin d\'œil'
              ].contains(s['label']))
          .toList(),
      '🐾 Animaux': _stickers
          .where((s) => ['Chien', 'Chat', 'Panda', 'Lion'].contains(s['label']))
          .toList(),
      '🍔 Nourriture': _stickers
          .where((s) => ['Pizza', 'Burger'].contains(s['label']))
          .toList(),
      '🎮 Activités': _stickers
          .where((s) => ['Jeux', 'Musique'].contains(s['label']))
          .toList(),
      '❤️ Cœurs': _stickers.where((s) => s['label']!.contains('Cœur')).toList(),
      '⭐ Symboles': _stickers
          .where((s) => ['Étoile', 'Feu'].contains(s['label']))
          .toList(),
    };
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('👀 Choisis un sticker',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DefaultTabController(
              length: categories.keys.length,
              child: Column(
                children: [
                  TabBar(
                      isScrollable: true,
                      tabs:
                          categories.keys.map((cat) => Tab(text: cat)).toList(),
                      labelColor: Colors.blue.shade700,
                      unselectedLabelColor: Colors.grey),
                  SizedBox(
                      height: MediaQuery.of(context).size.height * 0.55,
                      child: TabBarView(
                        children: categories.values.map((stickerList) {
                          if (stickerList.isEmpty) {
                            return const Center(child: Text('Aucun sticker'));
                          }
                          return GridView.builder(
                            padding: const EdgeInsets.all(8),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4),
                            itemCount: stickerList.length,
                            itemBuilder: (context, index) {
                              final sticker = stickerList[index];
                              return GestureDetector(
                                onTap: () {
                                  Navigator.pop(context);
                                  _sendMessage(sticker: sticker['emoji']);
                                },
                                child: Container(
                                  margin: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                            color:
                                                Colors.black.withValues(alpha: 0.05),
                                            blurRadius: 2,
                                            offset: const Offset(0, 2))
                                      ]),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(sticker['emoji']!,
                                          style: const TextStyle(fontSize: 40)),
                                      const SizedBox(height: 4),
                                      Text(sticker['label'] ?? '',
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey.shade600),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        }).toList(),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PRIVATE CHAT SCREEN
// ============================================================
class PrivateChatScreen extends StatefulWidget {
  final Utilisateur currentUser;
  final Utilisateur otherUser;
  const PrivateChatScreen(
      {super.key, required this.currentUser, required this.otherUser});

  @override
  State<PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  List<MessagePrive> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  void _loadMessages() {
    _messages = AppService.getMessagesPrives(
        widget.currentUser.id, widget.otherUser.id);
    setState(() {});
  }

  void _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;
    final msg = MessagePrive(
        id: 'priv_${DateTime.now().millisecondsSinceEpoch}',
        expediteurId: widget.currentUser.id,
        destinataireId: widget.otherUser.id,
        contenu: content,
        type: 'text',
        timestamp: DateTime.now(),
        lu: false);
    await AppService.addMessagePrive(msg);
    setState(() {
      _messages.add(msg);
      _messageController.clear();
    });
    await NotificationService.showNotification(
        title: '💬 Message privé',
        body:
            '${widget.currentUser.prenom} ${widget.currentUser.nom}: $content');
    IA.addToContext(
        'Message privé de ${widget.currentUser.prenom} à ${widget.otherUser.prenom}: $content');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: widget.otherUser.photoPath.isNotEmpty
                  ? FileImage(File(widget.otherUser.photoPath))
                  : const AssetImage('assets/images/avatar_default.jpeg')
                      as ImageProvider,
            ),
            const SizedBox(width: 8),
            Text('${widget.otherUser.prenom} ${widget.otherUser.nom}'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(
                      '${widget.otherUser.prenom} ${widget.otherUser.nom}'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundImage: widget.otherUser.photoPath.isNotEmpty
                            ? FileImage(File(widget.otherUser.photoPath))
                            : const AssetImage(
                                    'assets/images/avatar_default.jpeg')
                                as ImageProvider,
                      ),
                      const SizedBox(height: 8),
                      Text(
                          '📚 Ateliers : ${widget.otherUser.ateliers.join(', ')}'),
                      const SizedBox(height: 4),
                      Text('🎯 Rôle : ${widget.otherUser.role}'),
                    ],
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Fermer')),
                  ],
                ),
              );
            },
          ),
          IconButton(
              icon: const Icon(Icons.call),
              onPressed: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => CallScreen(
                            callWith: widget.otherUser.id,
                            callWithName:
                                '${widget.otherUser.prenom} ${widget.otherUser.nom}',
                            isVideoCall: false,
                            currentUser: widget.currentUser)));
              }),
          IconButton(
              icon: const Icon(Icons.videocam),
              onPressed: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => CallScreen(
                            callWith: widget.otherUser.id,
                            callWithName:
                                '${widget.otherUser.prenom} ${widget.otherUser.nom}',
                            isVideoCall: true,
                            currentUser: widget.currentUser)));
              }),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
              image: AssetImage('assets/images/private_chat_bg.jpeg'),
              fit: BoxFit.cover,
              opacity: 0.1),
        ),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages.reversed.toList()[index];
                  final isMine = msg.expediteurId == widget.currentUser.id;
                  final sender = isMine ? widget.currentUser : widget.otherUser;
                  final fontFamily = AppService.getFontFamily(sender.id);
                  final textColor = AppService.getTextColor(sender.id);
                  final fontSize = AppService.getFontSize(sender.id);
                  return Align(
                    alignment:
                        isMine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isMine
                            ? Colors.blue.shade100
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(msg.contenu,
                              style: TextStyle(
                                  fontFamily: fontFamily == 'System'
                                      ? null
                                      : fontFamily,
                                  color: textColor,
                                  fontSize: fontSize)),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                  '${msg.timestamp.hour}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey)),
                              if (isMine && msg.lu) const SizedBox(width: 4),
                              if (isMine && msg.lu)
                                const Icon(Icons.done_all,
                                    size: 12, color: Colors.blue),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  boxShadow: const [
                    BoxShadow(
                        offset: Offset(0, -2),
                        blurRadius: 4,
                        color: Colors.black12)
                  ]),
              child: Row(
                children: [
                  IconButton(
                      icon: const Icon(Icons.image, color: Colors.green),
                      onPressed: () async {
                        final picker = ImagePicker();
                        final pickedFile =
                            await picker.pickImage(source: ImageSource.gallery);
                        if (pickedFile != null) {
                          final msg = MessagePrive(
                              id: 'priv_${DateTime.now().millisecondsSinceEpoch}',
                              expediteurId: widget.currentUser.id,
                              destinataireId: widget.otherUser.id,
                              contenu: pickedFile.path,
                              type: 'image',
                              timestamp: DateTime.now(),
                              lu: false);
                          await AppService.addMessagePrive(msg);
                          setState(() => _messages.add(msg));
                        }
                      }),
                  IconButton(
                      icon: const Icon(Icons.gif_box, color: Colors.purple),
                      onPressed: () async {
                        final picker = ImagePicker();
                        final pickedFile =
                            await picker.pickImage(source: ImageSource.gallery);
                        if (pickedFile != null &&
                            (pickedFile.path.endsWith('.gif') ||
                                pickedFile.path.endsWith('.webp'))) {
                          final msg = MessagePrive(
                              id: 'priv_${DateTime.now().millisecondsSinceEpoch}',
                              expediteurId: widget.currentUser.id,
                              destinataireId: widget.otherUser.id,
                              contenu: pickedFile.path,
                              type: 'gif',
                              timestamp: DateTime.now(),
                              lu: false);
                          await AppService.addMessagePrive(msg);
                          setState(() => _messages.add(msg));
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Veuillez sélectionner un fichier GIF')));
                        }
                      }),
                  IconButton(
                      icon:
                          const Icon(Icons.emoji_emotions, color: Colors.blue),
                      onPressed: _showStickerPicker),
                  Expanded(
                      child: TextField(
                          controller: _messageController,
                          decoration: const InputDecoration(
                              hintText: 'Message privé...',
                              border: InputBorder.none,
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 12)),
                          onSubmitted: (_) => _sendMessage())),
                  IconButton(
                      icon: const Icon(Icons.send, color: Colors.blue),
                      onPressed: _sendMessage),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStickerPicker() {
    final List<Map<String, String>> stickers = [
      {'emoji': '😊', 'label': 'Sourire'},
      {'emoji': '😂', 'label': 'Rire'},
      {'emoji': '❤️', 'label': 'Amour'},
      {'emoji': '🤗', 'label': 'Câlin'},
      {'emoji': '😎', 'label': 'Cool'},
      {'emoji': '🥳', 'label': 'Fête'},
      {'emoji': '🤔', 'label': 'Réflexion'},
      {'emoji': '😅', 'label': 'Gêné'},
      {'emoji': '😘', 'label': 'Bisou'},
      {'emoji': '🥰', 'label': 'Tendre'},
      {'emoji': '😁', 'label': 'Sourire'},
      {'emoji': '😇', 'label': 'Ange'},
      {'emoji': '😈', 'label': 'Diable'},
      {'emoji': '🤩', 'label': 'Étoiles'},
      {'emoji': '🤪', 'label': 'Fou'},
      {'emoji': '😜', 'label': 'Clin d\'œil'},
    ];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('👀 Choisis un sticker',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4),
                itemCount: stickers.length,
                itemBuilder: (context, index) {
                  final sticker = stickers[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      final msg = MessagePrive(
                          id: 'priv_${DateTime.now().millisecondsSinceEpoch}',
                          expediteurId: widget.currentUser.id,
                          destinataireId: widget.otherUser.id,
                          contenu: sticker['emoji']!,
                          type: 'sticker',
                          timestamp: DateTime.now(),
                          lu: false);
                      AppService.addMessagePrive(msg);
                      setState(() => _messages.add(msg));
                    },
                    child: Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 2,
                                offset: const Offset(0, 2))
                          ]),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(sticker['emoji']!,
                              style: const TextStyle(fontSize: 40)),
                          const SizedBox(height: 4),
                          Text(sticker['label'] ?? '',
                              style: TextStyle(
                                  fontSize: 10, color: Colors.grey.shade600),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// ============================================================
// PARTIE 5A – ATELIER + ATELIER DETAIL
// ============================================================

// ============================================================
// ATELIER SCREEN
// ============================================================
class AtelierScreen extends StatefulWidget {
  final Utilisateur user;
  const AtelierScreen({super.key, required this.user});

  @override
  State<AtelierScreen> createState() => _AtelierScreenState();
}

class _AtelierScreenState extends State<AtelierScreen> {
  final List<String> _ateliersDisponibles = [
    'Communication',
    'Artiste',
    'Stratège',
    'Protocole'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🏛️ Ateliers'),
        backgroundColor: Colors.blue.shade900,
        actions: [
          if (widget.user.role == 'superadmin')
            IconButton(
                icon: const Icon(Icons.add_box), onPressed: _createNewAtelier),
          if (widget.user.role == 'superadmin')
            IconButton(
                icon: const Icon(Icons.admin_panel_settings),
                onPressed: () => _showSuperAdminPanel()),
          if (widget.user.role == 'admin')
            IconButton(
                icon: const Icon(Icons.admin_panel_settings),
                onPressed: () => _showAdminPanel()),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: AppService.atelierBox.listenable(),
        builder: (context, Box<Atelier> box, _) {
          final ateliers = AppService.getAteliers();
          final allNames = ateliers.map((a) => a.nom).toSet().toList();
          if (allNames.isEmpty) {
            return const Center(child: Text('Aucun atelier disponible'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: allNames.length,
            itemBuilder: (context, index) {
              final nom = allNames[index];
              final atelier = ateliers.firstWhere((a) => a.nom == nom,
                  orElse: () => Atelier(nom: nom));
              final isMember = atelier.membres.contains(widget.user.id);
              final isResponsable = atelier.responsableId == widget.user.id;
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 3,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                        'assets/images/atelier_${nom.toLowerCase()}.jpeg',
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.group, size: 48)),
                  ),
                  title: Text(nom,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      isMember
                          ? '✅ Membre • ${atelier.membres.length} membres'
                          : atelier.estValide
                              ? '🔒 Atelier validé'
                              : '⏳ En attente de responsable',
                      style: TextStyle(
                          color:
                              isMember ? Colors.green.shade700 : Colors.grey)),
                  trailing: isResponsable
                      ? const Chip(
                          label: Text('Responsable'),
                          backgroundColor: Colors.green,
                          labelStyle: TextStyle(color: Colors.white))
                      : null,
                  onTap: () {
                    if (!isMember && widget.user.role != 'superadmin') {
                      _showJoinAtelierDialog(nom);
                      return;
                    }
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => AtelierDetailScreen(
                                atelierNom: nom,
                                user: widget.user,
                                isResponsable: isResponsable)));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _createNewAtelier() {
    final TextEditingController nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('📚 Créer un atelier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Nom du nouvel atelier :'),
            const SizedBox(height: 12),
            TextField(
                controller: nameController,
                decoration: const InputDecoration(
                    hintText: 'Ex: Innovation', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) {
                _showSnackbar('Veuillez entrer un nom');
                return;
              }
              if (AppService.getAtelier(name) != null) {
                _showSnackbar('Un atelier avec ce nom existe déjà');
                return;
              }
              AppService.updateAtelier(Atelier(nom: name));
              Navigator.pop(context);
              _showSnackbar('Atelier "$name" créé avec succès');
              setState(() {});
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }

  void _showJoinAtelierDialog(String nom) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Rejoindre $nom'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Veuillez entrer votre nom complet pour validation :'),
            SizedBox(height: 16),
            TextField(
                decoration: InputDecoration(
                    hintText: 'Nom complet', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () {
                _showSnackbar('Demande envoyée au responsable de l\'atelier');
                Navigator.pop(context);
              },
              child: const Text('Envoyer')),
        ],
      ),
    );
  }

  void _showSuperAdminPanel() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('👑 Administration Super Admin'),
        content: SizedBox(
          width: double.maxFinite,
          child: ValueListenableBuilder(
            valueListenable: AppService.userBox.listenable(),
            builder: (context, Box<Utilisateur> box, _) {
              final users = AppService.getUsers();
              final pendingUsers =
                  users.where((u) => u.role == 'pending').toList();
              final ateliers = AppService.getAteliers();
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('📋 Utilisateurs en attente',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    if (pendingUsers.isEmpty)
                      const Text('Aucun utilisateur en attente')
                    else
                      ...pendingUsers.map((u) => ListTile(
                            title: Text('${u.prenom} ${u.nom}'),
                            trailing: ElevatedButton(
                              onPressed: () async {
                                await AppService.approveUser(u.id);
                                setState(() {});
                                NotificationService.showNotification(
                                    title: '✅ Compte approuvé',
                                    body:
                                        '${u.prenom} ${u.nom} est maintenant approuvé');
                              },
                              child: const Text('Approuver'),
                            ),
                          )),
                    const Divider(),
                    const Text('🏛️ Gestion des responsables d\'atelier',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    ...ateliers.map((a) {
                      final hasResponsable = a.responsableId.isNotEmpty;
                      return ListTile(
                        title: Text('${a.nom} ${hasResponsable ? "✅" : "⏳"}'),
                        subtitle: hasResponsable
                            ? Text(
                                'Responsable: ${AppService.getUser(a.responsableId)?.prenom} ${AppService.getUser(a.responsableId)?.nom}')
                            : const Text('Aucun responsable'),
                        trailing: !hasResponsable
                            ? ElevatedButton(
                                onPressed: () =>
                                    _selectAtelierResponsable(a.nom),
                                child: const Text('Désigner responsable'))
                            : IconButton(
                                icon: const Icon(Icons.remove_circle,
                                    color: Colors.red),
                                onPressed: () {
                                  final oldResp =
                                      AppService.getUser(a.responsableId);
                                  if (oldResp != null) {
                                    oldResp.role = 'user';
                                    oldResp.atelierResponsable = null;
                                    AppService.updateUser(oldResp);
                                  }
                                  a.responsableId = '';
                                  a.estValide = false;
                                  AppService.updateAtelier(a);
                                  setState(() {});
                                },
                              ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'))
        ],
      ),
    );
  }

  void _selectAtelierResponsable(String atelierNom) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Choisir responsable pour $atelierNom'),
        content: SizedBox(
          width: double.maxFinite,
          child: ValueListenableBuilder(
            valueListenable: AppService.userBox.listenable(),
            builder: (context, Box<Utilisateur> box, _) {
              final users = AppService.getUsers()
                  .where((u) =>
                      u.estApprouve &&
                      u.role != 'superadmin' &&
                      u.role != 'admin')
                  .toList();
              if (users.isEmpty) {
                return const Text('Aucun utilisateur disponible');
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: users.map((u) {
                  final isAlreadyResponsable = u.role == 'responsable_atelier';
                  return ListTile(
                    title: Text('${u.prenom} ${u.nom}'),
                    subtitle: Text(isAlreadyResponsable
                        ? '✅ Déjà responsable'
                        : 'Disponible'),
                    trailing: !isAlreadyResponsable
                        ? ElevatedButton(
                            onPressed: () async {
                              await AppService.setAtelierResponsable(
                                  atelierNom, u.id);
                              Navigator.pop(context);
                              Navigator.pop(context);
                              setState(() {});
                              NotificationService.showNotification(
                                  title: '🏛️ Responsable d\'atelier désigné',
                                  body:
                                      '${u.prenom} ${u.nom} est responsable de $atelierNom');
                              _showSnackbar(
                                  '${u.prenom} ${u.nom} est maintenant responsable');
                            },
                            child: const Text('Choisir'),
                          )
                        : const Text('Déjà responsable'),
                  );
                }).toList(),
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'))
        ],
      ),
    );
  }

  void _showAdminPanel() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🛡️ Administration'),
        content: SizedBox(
          width: double.maxFinite,
          child: ValueListenableBuilder(
            valueListenable: AppService.userBox.listenable(),
            builder: (context, Box<Utilisateur> box, _) {
              final users = AppService.getUsers()
                  .where((u) => u.role == 'pending')
                  .toList();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Utilisateurs en attente :'),
                  if (users.isEmpty)
                    const Text('Aucun utilisateur en attente')
                  else
                    ...users.map((u) => ListTile(
                          title: Text('${u.prenom} ${u.nom}'),
                          trailing: ElevatedButton(
                            onPressed: () async {
                              await AppService.approveUser(u.id);
                              setState(() {});
                              NotificationService.showNotification(
                                  title: '✅ Compte approuvé',
                                  body:
                                      '${u.prenom} ${u.nom} est maintenant approuvé');
                            },
                            child: const Text('Approuver'),
                          ),
                        )),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'))
        ],
      ),
    );
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

// ============================================================
// ATELIER DETAIL SCREEN
// ============================================================
class AtelierDetailScreen extends StatefulWidget {
  final String atelierNom;
  final Utilisateur user;
  final bool isResponsable;
  const AtelierDetailScreen(
      {super.key,
      required this.atelierNom,
      required this.user,
      required this.isResponsable});

  @override
  State<AtelierDetailScreen> createState() => _AtelierDetailScreenState();
}

class _AtelierDetailScreenState extends State<AtelierDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<String> _chatMessages = [];

  @override
  Widget build(BuildContext context) {
    final atelier = AppService.getAtelier(widget.atelierNom);
    if (atelier == null) {
      return Scaffold(
          appBar: AppBar(title: Text(widget.atelierNom)),
          body: const Center(child: Text('Atelier non trouvé')));
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.atelierNom),
          backgroundColor: Colors.blue.shade900,
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.chat), text: 'Discussion'),
            Tab(icon: Icon(Icons.folder), text: 'Archives'),
            Tab(icon: Icon(Icons.text_snippet), text: 'Transcriptions')
          ]),
          actions: [
            if (widget.isResponsable || widget.user.role == 'superadmin')
              IconButton(
                  icon: const Icon(Icons.person_add),
                  onPressed: _addMemberToAtelier)
          ],
        ),
        body: TabBarView(
          children: [
            _buildChatTab(),
            _buildArchivesTab(atelier),
            _buildTranscriptionsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildChatTab() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _chatMessages.length,
            itemBuilder: (context, index) => Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12)),
                child: Text(_chatMessages[index])),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.grey.shade100, boxShadow: const [
            BoxShadow(
                offset: Offset(0, -2),
                blurRadius: 4,
                color: Colors.black12)
          ]),
          child: Row(
            children: [
              Expanded(
                  child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                          hintText: 'Message de l\'atelier...',
                          border: InputBorder.none),
                      onSubmitted: (_) => _sendAtelierMessage())),
              IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: _sendAtelierMessage),
            ],
          ),
        ),
      ],
    );
  }

  void _sendAtelierMessage() {
    if (_messageController.text.trim().isNotEmpty) {
      setState(() {
        _chatMessages
            .add('${widget.user.prenom}: ${_messageController.text.trim()}');
        _messageController.clear();
      });
    }
  }

  Widget _buildArchivesTab(Atelier atelier) {
    final archives = atelier.archives;
    return Column(
      children: [
        if (widget.isResponsable || widget.user.role == 'superadmin')
          Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                  onPressed: () => _uploadArchive(atelier),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Publier une archive'))),
        Expanded(
          child: archives.isEmpty
              ? const Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                      Icon(Icons.folder_open, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('Aucune archive',
                          style: TextStyle(color: Colors.grey))
                    ]))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: archives.length,
                  itemBuilder: (context, index) {
                    final filePath = archives[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.file_present),
                        title: Text(filePath.split('/').last),
                        subtitle: const Text('Publié dans les archives'),
                        trailing: (widget.isResponsable ||
                                widget.user.role == 'superadmin')
                            ? IconButton(
                                icon:
                                    const Icon(Icons.delete, color: Colors.red),
                                onPressed: () =>
                                    _showDeleteConfirmation(filePath, atelier))
                            : null,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _uploadArchive(Atelier atelier) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      await AppService.addArchiveToAtelier(widget.atelierNom, pickedFile.path);
      setState(() {});
      _showSnackbar('Archive publiée');
      final transcription = Transcription(
          id: 'trans_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Archive - ${pickedFile.path.split('/').last}',
          content: await TranscriptionService.transcribeArchiveVideo(
              videoName: pickedFile.path.split('/').last,
              uploadedBy: '${widget.user.prenom} ${widget.user.nom}'),
          type: 'video',
          userId: widget.user.id,
          atelierNom: widget.atelierNom,
          timestamp: DateTime.now());
      await AppService.addTranscription(transcription);
    }
  }

  void _showDeleteConfirmation(String filePath, Atelier atelier) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'archive ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () {
                atelier.archives.remove(filePath);
                AppService.updateAtelier(atelier);
                setState(() {});
                Navigator.pop(context);
                _showSnackbar('Archive supprimée');
              },
              child:
                  const Text('Supprimer', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  Widget _buildTranscriptionsTab() {
    return FutureBuilder(
      future: Future.value(AppService.transcriptionBox.values.toList()),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final filtered = snapshot.data!
            .where((t) => t.atelierNom == widget.atelierNom)
            .toList();
        if (filtered.isEmpty) {
          return const Center(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                Icon(Icons.text_snippet, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('Aucune transcription',
                    style: TextStyle(color: Colors.grey))
              ]));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final t = filtered[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                leading: Icon(t.type == 'call'
                    ? Icons.call
                    : t.type == 'video'
                        ? Icons.videocam
                        : Icons.audio_file),
                title: Text(t.title),
                subtitle: Text(
                    '${t.type} • ${t.timestamp.day}/${t.timestamp.month}/${t.timestamp.year}'),
                children: [
                  Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('📝 Transcription',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text(t.content, style: const TextStyle(height: 1.5))
                          ]))
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _addMemberToAtelier() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un membre'),
        content: ValueListenableBuilder(
          valueListenable: AppService.userBox.listenable(),
          builder: (context, Box<Utilisateur> box, _) {
            final users = AppService.getUsers()
                .where((u) => u.estApprouve && u.role != 'superadmin')
                .toList();
            final atelier = AppService.getAtelier(widget.atelierNom);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: users.map((u) {
                final isMember = atelier?.membres.contains(u.id) ?? false;
                return ListTile(
                  title: Text('${u.prenom} ${u.nom}'),
                  subtitle: Text(isMember ? '✅ Déjà membre' : '❌ Non membre'),
                  trailing: isMember
                      ? IconButton(
                          icon: const Icon(Icons.remove_circle,
                              color: Colors.red),
                          onPressed: () => _removeMember(u.id))
                      : ElevatedButton(
                          onPressed: () => _addMember(u.id),
                          child: const Text('Ajouter')),
                );
              }).toList(),
            );
          },
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'))
        ],
      ),
    );
  }

  void _addMember(String userId) async {
    await AppService.addMemberToAtelier(widget.atelierNom, userId);
    setState(() {});
    _showSnackbar('Membre ajouté');
  }

  void _removeMember(String userId) async {
    final atelier = AppService.getAtelier(widget.atelierNom);
    if (atelier != null && atelier.responsableId == userId) {
      _showSnackbar('Impossible de supprimer le responsable');
      return;
    }
    await AppService.removeMemberFromAtelier(widget.atelierNom, userId);
    setState(() {});
    _showSnackbar('Membre supprimé');
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
// ============================================================
// PARTIE 5B – ANNONCES + IA
// ============================================================

// ============================================================
// ANNONCES SCREEN
// ============================================================
class AnnoncesScreen extends StatefulWidget {
  final Utilisateur user;
  const AnnoncesScreen({super.key, required this.user});

  @override
  State<AnnoncesScreen> createState() => _AnnoncesScreenState();
}

class _AnnoncesScreenState extends State<AnnoncesScreen> {
  @override
  Widget build(BuildContext context) {
    final canPublish = widget.user.role == 'superadmin' ||
        widget.user.role == 'admin' ||
        widget.user.role == 'responsable_atelier';
    return Scaffold(
      appBar: AppBar(
          title: const Text('📢 Annonces'),
          backgroundColor: Colors.blue.shade900,
          actions: [
            if (canPublish)
              IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _createAnnonce())
          ]),
      body: Column(
        children: [
          Image.asset('assets/images/annonces_banner.jpeg',
              width: double.infinity,
              height: 150,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(height: 150)),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: AppService.annonceBox.listenable(),
              builder: (context, Box<Annonce> box, _) {
                final annonces = AppService.getAnnonces();
                if (annonces.isEmpty) {
                  return const Center(
                      child: Text('Aucune annonce pour le moment'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: annonces.length,
                  itemBuilder: (context, index) {
                    final annonce = annonces[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(annonce.titre,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text(annonce.contenu),
                            const SizedBox(height: 8),
                            Text(
                                '📅 ${DateFormat('dd/MM/yyyy à HH:mm').format(annonce.dateEvenement)}',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.grey)),
                            if (widget.user.role == 'superadmin')
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.blue),
                                      onPressed: () => _editAnnonce(annonce)),
                                  IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () {
                                        AppService.deleteAnnonce(annonce.id);
                                        setState(() {});
                                      }),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _createAnnonce() {
    final TextEditingController titreController = TextEditingController();
    final TextEditingController contenuController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 7));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouvelle annonce'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: titreController,
                decoration: const InputDecoration(
                    labelText: 'Titre', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
                controller: contenuController,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Contenu', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            ListTile(
              title: Text(
                  '📅 ${DateFormat('dd/MM/yyyy HH:mm').format(selectedDate)}'),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final date = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)));
                if (date != null) {
                  final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(selectedDate));
                  if (time != null) {
                    selectedDate = DateTime(date.year, date.month, date.day,
                        time.hour, time.minute);
                    setState(() {});
                  }
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          TextButton(
            onPressed: () async {
              if (titreController.text.isNotEmpty &&
                  contenuController.text.isNotEmpty) {
                final annonce = Annonce(
                    id: 'annonce_${DateTime.now().millisecondsSinceEpoch}',
                    titre: titreController.text.trim(),
                    contenu: contenuController.text.trim(),
                    dateEvenement: selectedDate,
                    publiePar: widget.user.id,
                    actif: true);
                await AppService.addAnnonce(annonce);
                await NotificationService.scheduleEventReminders(
                    eventTitle: annonce.titre,
                    eventDate: annonce.dateEvenement,
                    eventContent: annonce.contenu);
                Navigator.pop(context);
                setState(() {});
                _showSnackbar('Annonce publiée avec rappels programmés');
                await NotificationService.showNotification(
                    title: '📢 Nouvelle annonce', body: annonce.titre);
              }
            },
            child: const Text('Publier'),
          ),
        ],
      ),
    );
  }

  void _editAnnonce(Annonce annonce) {
    final TextEditingController titreController =
        TextEditingController(text: annonce.titre);
    final TextEditingController contenuController =
        TextEditingController(text: annonce.contenu);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier l\'annonce'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: titreController,
                decoration: const InputDecoration(
                    labelText: 'Titre', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
                controller: contenuController,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Contenu', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              annonce.titre = titreController.text.trim();
              annonce.contenu = contenuController.text.trim();
              AppService.updateAnnonce(annonce);
              Navigator.pop(context);
              setState(() {});
              _showSnackbar('Annonce modifiée');
            },
            child: const Text('Sauvegarder'),
          ),
        ],
      ),
    );
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

// ============================================================
// IA SCREEN
// ============================================================
class IAScreen extends StatefulWidget {
  final Utilisateur user;
  const IAScreen({super.key, required this.user});

  @override
  State<IAScreen> createState() => _IAScreenState();
}

class _IAScreenState extends State<IAScreen> {
  final TextEditingController _questionController = TextEditingController();
  final List<Map<String, String>> _conversation = [];
  bool _isLoading = false;

  void _askQuestion() async {
    final question = _questionController.text.trim();
    if (question.isEmpty) return;
    setState(() {
      _conversation.add({'role': 'user', 'content': question});
      _isLoading = true;
      _questionController.clear();
    });
    final response =
        await IA.ask(question, widget.user.id, widget.user.ateliers);
    setState(() {
      _conversation.add({'role': 'assistant', 'content': response});
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('🧠 Assistant IA'),
          backgroundColor: Colors.blue.shade900),
      body: Column(
        children: [
          Expanded(
            child: _conversation.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.psychology, size: 80, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('Posez votre question',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 8),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                              'Je peux répondre avec des versets bibliques, des informations sur le groupe, ou des conseils selon votre situation.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey)),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _conversation.length,
                    itemBuilder: (context, index) {
                      final msg = _conversation[index];
                      final isUser = msg['role'] == 'user';
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isUser
                                ? Colors.blue.shade100
                                : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: isUser
                                    ? Colors.blue.shade300
                                    : Colors.green.shade300),
                          ),
                          constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.85),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isUser)
                                const Row(children: [
                                  Icon(Icons.psychology,
                                      size: 16, color: Colors.green),
                                  SizedBox(width: 4),
                                  Text('IA Assistant',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green))
                                ]),
                              const SizedBox(height: 4),
                              Text(msg['content']!,
                                  style: TextStyle(
                                      fontSize: isUser ? 16 : 15, height: 1.5)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_isLoading)
            const Padding(
                padding: EdgeInsets.all(8),
                child: Row(children: [
                  SizedBox(width: 16),
                  SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 12),
                  Text('L\'IA réfléchit...')
                ])),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.grey.shade100, boxShadow: const [
              BoxShadow(
                  offset: Offset(0, -2),
                  blurRadius: 4,
                  color: Colors.black12)
            ]),
            child: Row(
              children: [
                Expanded(
                    child: TextField(
                        controller: _questionController,
                        decoration: const InputDecoration(
                            hintText: 'Posez votre question...',
                            border: InputBorder.none,
                            contentPadding:
                                EdgeInsets.symmetric(horizontal: 12)),
                        onSubmitted: (_) => _askQuestion())),
                IconButton(
                    icon: const Icon(Icons.send, color: Colors.green),
                    onPressed: _isLoading ? null : _askQuestion),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ============================================================
// PARTIE 5C – PROFIL + PARAMÈTRES
// ============================================================

// ============================================================
// PROFILE SCREEN
// ============================================================
class ProfileScreen extends StatelessWidget {
  final Utilisateur user;
  final VoidCallback onLogout;
  const ProfileScreen({super.key, required this.user, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('👤 Mon Profil'),
          backgroundColor: Colors.blue.shade900),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 70,
                  backgroundImage: user.photoPath.isNotEmpty
                      ? FileImage(File(user.photoPath))
                      : const AssetImage('assets/images/avatar_default.jpeg')
                          as ImageProvider,
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                      color: Colors.blue, shape: BoxShape.circle),
                  child: GestureDetector(
                      onTap: () => _changePhoto(context),
                      child: const Icon(Icons.camera_alt,
                          color: Colors.white, size: 22)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
                onPressed: () => _changePhoto(context),
                icon: const Icon(Icons.camera_alt, size: 16),
                label: const Text('Changer la photo')),
            const SizedBox(height: 16),
            Text('${user.prenom} ${user.nom}',
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Chip(
              label: Text(
                  user.role == 'superadmin'
                      ? '👑 Super Administrateur'
                      : user.role == 'admin'
                          ? '🛡️ Administrateur'
                          : user.role == 'responsable_atelier'
                              ? '📋 Responsable d\'atelier'
                              : user.role == 'pending'
                                  ? '⏳ En attente de validation'
                                  : '👤 Utilisateur',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              backgroundColor: user.role == 'superadmin'
                  ? Colors.amber.shade100
                  : user.role == 'admin'
                      ? Colors.orange.shade100
                      : user.role == 'responsable_atelier'
                          ? Colors.green.shade100
                          : user.role == 'pending'
                              ? Colors.grey.shade300
                              : Colors.blue.shade100,
            ),
            if (user.atelierResponsable != null)
              Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Chip(
                      label: Text(
                          '🏛️ Responsable : ${user.atelierResponsable}',
                          style: const TextStyle(fontWeight: FontWeight.w500)),
                      backgroundColor: Colors.green.shade100)),
            const SizedBox(height: 24),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildInfoRow(Icons.verified, 'Statut',
                        user.estApprouve ? '✅ Approuvé' : '⏳ En attente'),
                    const Divider(),
                    _buildInfoRow(Icons.group, 'Ateliers',
                        user.ateliers.length.toString()),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('📚 Mes ateliers',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    if (user.ateliers.isEmpty)
                      const Text('Aucun atelier',
                          style: TextStyle(color: Colors.grey))
                    else
                      Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: user.ateliers
                              .map((atelier) => Chip(
                                  label: Text(atelier),
                                  backgroundColor: Colors.blue.shade50,
                                  avatar: const Icon(Icons.group, size: 16)))
                              .toList()),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.text_snippet, color: Colors.purple),
                title: const Text('📝 Mes transcriptions'),
                subtitle: const Text('Voir toutes vos transcriptions'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => MyTranscriptionsScreen(user: user))),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('🚪 Déconnexion'),
                      content:
                          const Text('Voulez-vous vraiment vous déconnecter ?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Annuler')),
                        ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              onLogout();
                            },
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade700),
                            child: const Text('Se déconnecter')),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.logout),
                label: const Text('Se déconnecter',
                    style: TextStyle(fontSize: 16)),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade100,
                    foregroundColor: Colors.red.shade900,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade700),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w500, color: Colors.grey.shade700)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Future<void> _changePhoto(BuildContext context) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 500,
        maxHeight: 500,
        imageQuality: 80);
    if (pickedFile != null) {
      final updatedUser = Utilisateur(
          id: user.id,
          nom: user.nom,
          prenom: user.prenom,
          photoPath: pickedFile.path,
          motDePasse: user.motDePasse,
          estApprouve: user.estApprouve,
          role: user.role,
          ateliers: user.ateliers,
          atelierResponsable: user.atelierResponsable);
      await AppService.updateUser(updatedUser);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Row(children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Photo de profil mise à jour !')
          ]),
          duration: Duration(seconds: 2)));
    }
  }

  void _showEditProfileDialog(BuildContext context) {
    final TextEditingController nomController =
        TextEditingController(text: user.nom);
    final TextEditingController prenomController =
        TextEditingController(text: user.prenom);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('✏️ Modifier le profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: prenomController,
                decoration: const InputDecoration(
                    labelText: 'Prénom',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person))),
            const SizedBox(height: 12),
            TextField(
                controller: nomController,
                decoration: const InputDecoration(
                    labelText: 'Nom',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person_outline))),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              final updatedUser = Utilisateur(
                  id: user.id,
                  nom: nomController.text.trim(),
                  prenom: prenomController.text.trim(),
                  photoPath: user.photoPath,
                  motDePasse: user.motDePasse,
                  estApprouve: user.estApprouve,
                  role: user.role,
                  ateliers: user.ateliers,
                  atelierResponsable: user.atelierResponsable);
              await AppService.updateUser(updatedUser);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Profil mis à jour !')));
            },
            child: const Text('Sauvegarder'),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SETTINGS SCREEN
// ============================================================
class SettingsScreen extends StatefulWidget {
  final Utilisateur user;
  const SettingsScreen({super.key, required this.user});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedFont = 'System';
  Color _selectedColor = Colors.black;
  bool _showReadReceipts = true;
  bool _isDarkMode = false;
  double _fontSize = 16.0;
  String _chatBg = 'default';

  final List<Map<String, String>> _fonts = [
    {'name': 'System', 'value': 'System'},
    {'name': 'Roboto', 'value': 'Roboto'},
    {'name': 'Open Sans', 'value': 'OpenSans'},
    {'name': 'Lato', 'value': 'Lato'},
    {'name': 'Montserrat', 'value': 'Montserrat'},
    {'name': 'Playfair Display', 'value': 'PlayfairDisplay'},
    {'name': 'Merriweather', 'value': 'Merriweather'},
    {'name': 'Poppins', 'value': 'Poppins'},
    {'name': 'Raleway', 'value': 'Raleway'},
    {'name': 'Nunito', 'value': 'Nunito'},
    {'name': 'Comic Sans MS', 'value': 'ComicSans'},
    {'name': 'Dancing Script', 'value': 'DancingScript'},
    {'name': 'Pacifico', 'value': 'Pacifico'},
  ];

  final List<Color> _colors = [
    Colors.black,
    Colors.blue,
    Colors.green,
    Colors.red,
    Colors.purple,
    Colors.orange,
    Colors.teal,
    Colors.pink,
    Colors.brown,
    Colors.indigo,
    Colors.cyan,
    Colors.deepPurple,
    Colors.amber,
    Colors.lime,
    Colors.deepOrange,
    Colors.blueGrey,
  ];

  final List<Map<String, String>> _chatBgs = [
    {'value': 'default', 'label': 'Défaut', 'icon': '🌐'},
    {'value': 'light', 'label': 'Clair', 'icon': '☀️'},
    {'value': 'dark', 'label': 'Sombre', 'icon': '🌙'},
    {'value': 'gradient', 'label': 'Dégradé', 'icon': '🌈'},
    {'value': 'waves', 'label': 'Vagues', 'icon': '🌊'},
    {'value': 'nature', 'label': 'Nature', 'icon': '🌿'},
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    _selectedFont = AppService.getFontFamily(widget.user.id);
    _selectedColor = AppService.getTextColor(widget.user.id);
    _showReadReceipts = AppService.getReadReceipts(widget.user.id);
    _isDarkMode = AppService.getDarkMode(widget.user.id);
    _fontSize = AppService.getFontSize(widget.user.id);
    _chatBg = AppService.getChatBackground(widget.user.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('⚙️ Paramètres'),
          backgroundColor: Colors.blue.shade900),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 3,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: SwitchListTile(
              title: const Text('🌙 Mode sombre'),
              subtitle: const Text(
                  'Activer le mode sombre pour toute l\'application'),
              value: _isDarkMode,
              onChanged: (value) {
                setState(() {
                  _isDarkMode = value;
                  AppService.setDarkMode(widget.user.id, value);
                });
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SettingsScreen(user: widget.user)));
              },
              secondary: Icon(_isDarkMode ? Icons.dark_mode : Icons.light_mode,
                  color: _isDarkMode ? Colors.grey : Colors.orange, size: 30),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 3,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('📝 Police des messages',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedFont,
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                        labelText: 'Choisir une police'),
                    items: _fonts
                        .map((font) => DropdownMenuItem<String>(
                            value: font['value'] as String,
                            child: Text(font['name'] as String,
                                style: TextStyle(
                                    fontFamily: font['value'] == 'System'
                                        ? null
                                        : font['value'] as String))))
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedFont = value!;
                        AppService.setFontFamily(widget.user.id, value);
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 3,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.format_size,
                          size: 20, color: Colors.grey),
                      Expanded(
                          child: Slider(
                              value: _fontSize,
                              min: 12,
                              max: 28,
                              divisions: 8,
                              label: '${_fontSize.toInt()} px',
                              onChanged: (value) {
                                setState(() {
                                  _fontSize = value;
                                  AppService.setFontSize(widget.user.id, value);
                                });
                              })),
                      Text('${_fontSize.toInt()} px',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text('Ajustez la taille du texte des messages',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 3,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🎨 Couleur du texte',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _colors
                          .map((color) => _buildColorChip(color))
                          .toList()),
                  const SizedBox(height: 8),
                  const Text('Choisissez la couleur de vos messages',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 3,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🖼️ Fond de chat',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children:
                          _chatBgs.map((bg) => _buildBgChip(bg)).toList()),
                  const SizedBox(height: 8),
                  const Text('Personnalisez l\'arrière-plan de vos discussions',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 3,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: SwitchListTile(
              title: const Text('✅ Confirmations de lecture'),
              subtitle: const Text('Voir si votre message a été lu'),
              value: _showReadReceipts,
              onChanged: (value) {
                setState(() {
                  _showReadReceipts = value;
                  AppService.setReadReceipts(widget.user.id, value);
                });
              },
              secondary: Icon(
                  _showReadReceipts ? Icons.visibility : Icons.visibility_off,
                  color: _showReadReceipts ? Colors.blue : Colors.grey),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 3,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.blue,
                          child: Text('M',
                              style: TextStyle(
                                  fontSize: 10, color: Colors.white))),
                      SizedBox(width: 8),
                      Text('Moi',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 12))
                    ]),
                    const SizedBox(height: 8),
                    Text('Ceci est un aperçu de vos messages.',
                        style: TextStyle(
                            fontFamily: _selectedFont == 'System'
                                ? null
                                : _selectedFont,
                            color: _selectedColor,
                            fontSize: _fontSize)),
                    const SizedBox(height: 4),
                    Text('Couleur : ${_selectedColor.toARGB32().toRadixString(16)}',
                        style:
                            const TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorChip(Color color) {
    final isSelected = _selectedColor == color;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedColor = color;
          AppService.setTextColor(
              widget.user.id, color.toARGB32().toRadixString(16));
        });
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: Colors.grey.shade700, width: 4)
              : null,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4)
          ],
        ),
        child: isSelected
            ? const Icon(Icons.check, color: Colors.white, size: 24)
            : null,
      ),
    );
  }

  Widget _buildBgChip(Map<String, String> bg) {
    final isSelected = _chatBg == bg['value'];
    return GestureDetector(
      onTap: () {
        setState(() {
          _chatBg = bg['value']!;
          AppService.setChatBackground(widget.user.id, bg['value']!);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.shade100 : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? Border.all(color: Colors.blue.shade700, width: 2)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(bg['icon']!),
            const SizedBox(width: 4),
            Text(bg['label']!,
                style: TextStyle(
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      ),
    );
  }
}
// ============================================================
// PARTIE 5D – ARCHIVES GÉNÉRALES + MES TRANSCRIPTIONS
// ============================================================

// ============================================================
// GENERAL ARCHIVES SCREEN
// ============================================================
class GeneralArchivesScreen extends StatelessWidget {
  final Utilisateur user;
  const GeneralArchivesScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('📁 Archives générales'),
          backgroundColor: Colors.blue.shade900),
      body: FutureBuilder(
        future: Future.value(AppService.atelierBox.values.toList()),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allArchives = <String>[];
          for (var atelier in snapshot.data!) {
            allArchives.addAll(atelier.archives);
          }
          if (allArchives.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/empty_archives.jpeg',
                      width: 120, height: 120),
                  const SizedBox(height: 16),
                  const Text('Aucune archive disponible',
                      style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: allArchives.length,
            itemBuilder: (context, index) {
              final filePath = allArchives[index];
              return Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: const Icon(Icons.file_present, color: Colors.blue),
                  title: Text(filePath.split('/').last),
                  subtitle: const Text('Publié dans les archives'),
                  trailing: IconButton(
                    icon: const Icon(Icons.download, color: Colors.green),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('📥 Téléchargement en cours...')));
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ============================================================
// MY TRANSCRIPTIONS SCREEN
// ============================================================
class MyTranscriptionsScreen extends StatelessWidget {
  final Utilisateur user;
  const MyTranscriptionsScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('📝 Mes transcriptions'),
          backgroundColor: Colors.blue.shade900),
      body: FutureBuilder(
        future: Future.value(AppService.transcriptionBox.values.toList()),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final transcriptions =
              snapshot.data!.where((t) => t.userId == user.id).toList();
          if (transcriptions.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.text_snippet, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Aucune transcription',
                      style: TextStyle(fontSize: 18, color: Colors.grey)),
                  Text(
                      'Les transcriptions de vos appels et vidéos apparaîtront ici',
                      style: TextStyle(fontSize: 14, color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: transcriptions.length,
            itemBuilder: (context, index) {
              final t = transcriptions[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 3,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: Icon(
                      t.type == 'call'
                          ? Icons.call
                          : t.type == 'video'
                              ? Icons.videocam
                              : Icons.audio_file,
                      color: t.type == 'call'
                          ? Colors.green
                          : t.type == 'video'
                              ? Colors.blue
                              : Colors.purple),
                  title: Text(t.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${t.type} • ${t.timestamp.day}/${t.timestamp.month}/${t.timestamp.year} à ${t.timestamp.hour}:${t.timestamp.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Colors.grey)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _showTranscriptionDialog(context, t),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showTranscriptionDialog(BuildContext context, Transcription t) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.title),
        content: SingleChildScrollView(
          child: Text(t.content, style: const TextStyle(height: 1.5)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer')),
          TextButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Copié dans le presse-papiers')));
            },
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('Copier'),
          ),
        ],
      ),
    );
  }
}
// ============================================================
// PARTIE 5E – APPELS (PRIVÉ + GROUPE)
// ============================================================

// ============================================================
// CALL SCREEN (PRIVÉ)
// ============================================================
class CallScreen extends StatefulWidget {
  final String callWith;
  final String callWithName;
  final bool isVideoCall;
  final Utilisateur currentUser;
  const CallScreen(
      {super.key,
      required this.callWith,
      required this.callWithName,
      required this.isVideoCall,
      required this.currentUser});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  bool _isMuted = false;
  bool _isSpeakerOn = true;
  bool _isCameraOn = true;
  bool _isVideoCall = false;
  late AnimationController _pulseController;
  int _callDuration = 0;
  bool _isConnecting = true;
  bool _isInCall = false;

  @override
  void initState() {
    super.initState();
    _isVideoCall = widget.isVideoCall;
    _pulseController =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat();
    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        _isConnecting = false;
        _isInCall = true;
      });
      _startTimer();
      NotificationService.showNotification(
          title: '📞 Appel en cours',
          body: 'Appel avec ${widget.callWithName}');
    });
  }

  void _startTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted && _isInCall) {
        setState(() => _callDuration++);
        return true;
      }
      return false;
    });
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _endCall() {
    setState(() => _isInCall = false);
    Navigator.pop(context);
    NotificationService.showNotification(
        title: '📞 Appel terminé',
        body:
            'Appel avec ${widget.callWithName} - ${_formatDuration(_callDuration)}');
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.blue.shade900, Colors.purple.shade900])),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isConnecting)
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) => Transform.scale(
                            scale: 1 + 0.1 * _pulseController.value,
                            child: CircleAvatar(
                                radius: 60,
                                backgroundColor: Colors.white30,
                                child: CircleAvatar(
                                    radius: 50,
                                    backgroundColor: Colors.blue.shade300,
                                    child: Text(
                                        widget.callWithName[0].toUpperCase(),
                                        style: const TextStyle(
                                            fontSize: 40,
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold))))),
                      )
                    else
                      Column(
                        children: [
                          CircleAvatar(
                              radius: 60,
                              backgroundColor: Colors.blue.shade300,
                              child: Text(widget.callWithName[0].toUpperCase(),
                                  style: const TextStyle(
                                      fontSize: 40,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                          const SizedBox(height: 16),
                          Text(widget.callWithName,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(_formatDuration(_callDuration),
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 16)),
                          if (_isVideoCall)
                            Positioned(
                                top: 20,
                                right: 20,
                                child: Container(
                                    width: 100,
                                    height: 140,
                                    decoration: BoxDecoration(
                                        color: Colors.grey.shade800,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: Colors.white, width: 2)),
                                    child: Center(
                                        child: Icon(Icons.person,
                                            color: Colors.grey.shade600,
                                            size: 40)))),
                        ],
                      ),
                    const Text('En cours de connexion',
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildCallButton(
                          icon: _isMuted ? Icons.mic_off : Icons.mic,
                          onPressed: () => setState(() => _isMuted = !_isMuted),
                          color: _isMuted ? Colors.red : Colors.white),
                      _buildCallButton(
                          icon: Icons.call_end,
                          onPressed: _endCall,
                          color: Colors.red,
                          size: 70),
                      _buildCallButton(
                          icon:
                              _isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                          onPressed: () =>
                              setState(() => _isSpeakerOn = !_isSpeakerOn),
                          color: _isSpeakerOn ? Colors.white : Colors.red),
                      if (_isVideoCall)
                        _buildCallButton(
                            icon: _isCameraOn
                                ? Icons.videocam
                                : Icons.videocam_off,
                            onPressed: () =>
                                setState(() => _isCameraOn = !_isCameraOn),
                            color: _isCameraOn ? Colors.white : Colors.red),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_isVideoCall)
                    TextButton(
                        onPressed: () => setState(() => _isVideoCall = false),
                        child: const Text('Basculer en audio',
                            style: TextStyle(color: Colors.white70))),
                ],
              ),
            ),
            Positioned(
                top: 16,
                left: 16,
                child: Row(children: [
                  IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: _endCall),
                  const Text('Appel',
                      style: TextStyle(color: Colors.white, fontSize: 18))
                ])),
          ],
        ),
      ),
    );
  }

  Widget _buildCallButton(
      {required IconData icon,
      required VoidCallback onPressed,
      Color color = Colors.white,
      double size = 60}) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2)),
          child: Icon(icon, color: color, size: size * 0.45)),
    );
  }
}

// ============================================================
// CREATE GROUP CALL SCREEN
// ============================================================
class CreateGroupCallScreen extends StatefulWidget {
  final Utilisateur currentUser;
  const CreateGroupCallScreen({super.key, required this.currentUser});

  @override
  State<CreateGroupCallScreen> createState() => _CreateGroupCallScreenState();
}

class _CreateGroupCallScreenState extends State<CreateGroupCallScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _isVideoCall = true;
  final List<Utilisateur> _selectedUsers = [];

  @override
  Widget build(BuildContext context) {
    final users = AppService.getUsers()
        .where((u) =>
            u.estApprouve &&
            u.id != widget.currentUser.id &&
            u.role != 'superadmin' &&
            u.role != 'admin')
        .toList();
    return Scaffold(
      appBar: AppBar(
          title: const Text('📹 Appel de groupe'),
          backgroundColor: Colors.blue.shade900),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                    labelText: 'Nom de la conférence',
                    hintText: 'Ex: Réunion stratégique',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.title))),
            const SizedBox(height: 16),
            Row(children: [
              const Text('Type d\'appel:'),
              const SizedBox(width: 16),
              ChoiceChip(
                  label: const Text('📹 Vidéo'),
                  selected: _isVideoCall,
                  onSelected: (s) => setState(() => _isVideoCall = s)),
              const SizedBox(width: 8),
              ChoiceChip(
                  label: const Text('🎵 Audio'),
                  selected: !_isVideoCall,
                  onSelected: (s) => setState(() => _isVideoCall = !s))
            ]),
            const SizedBox(height: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Participants (${_selectedUsers.length})',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Expanded(
                    child: users.isEmpty
                        ? const Center(
                            child: Text('Aucun utilisateur disponible'))
                        : ListView.builder(
                            itemCount: users.length,
                            itemBuilder: (context, index) {
                              final user = users[index];
                              final isSelected = _selectedUsers.contains(user);
                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundImage: user.photoPath.isNotEmpty
                                        ? FileImage(File(user.photoPath))
                                        : null,
                                    child: user.photoPath.isEmpty
                                        ? Text(user.prenom[0].toUpperCase())
                                        : null,
                                  ),
                                  title: Text('${user.prenom} ${user.nom}'),
                                  subtitle: Text(user.ateliers.isEmpty
                                      ? 'Aucun atelier'
                                      : user.ateliers.join(', ')),
                                  trailing: Checkbox(
                                      value: isSelected,
                                      onChanged: (_) => setState(() {
                                            if (isSelected) {
                                              _selectedUsers.remove(user);
                                            } else {
                                              _selectedUsers.add(user);
                                            }
                                          })),
                                  onTap: () => setState(() {
                                    if (isSelected) {
                                      _selectedUsers.remove(user);
                                    } else {
                                      _selectedUsers.add(user);
                                    }
                                  }),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _selectedUsers.isEmpty
                    ? null
                    : () async {
                        final confId = await ConferenceService.createConference(
                            creatorId: widget.currentUser.id,
                            conferenceName: _nameController.text.trim().isEmpty
                                ? 'Conférence de ${widget.currentUser.prenom}'
                                : _nameController.text.trim());
                        for (var u in _selectedUsers) {
                          await ConferenceService.joinConference(
                              conferenceId: confId, userId: u.id);
                        }
                        Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (_) => GroupCallScreen(
                                    conferenceId: confId,
                                    conferenceName: _nameController.text
                                            .trim()
                                            .isEmpty
                                        ? 'Conférence de ${widget.currentUser.prenom}'
                                        : _nameController.text.trim(),
                                    currentUser: widget.currentUser,
                                    isVideoCall: _isVideoCall)));
                      },
                icon: Icon(_isVideoCall ? Icons.videocam : Icons.call),
                label: Text(
                    'Lancer l\'appel (${_selectedUsers.length} participants)'),
                style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// GROUP CALL SCREEN
// ============================================================
class GroupCallScreen extends StatefulWidget {
  final String conferenceId;
  final String conferenceName;
  final Utilisateur currentUser;
  final bool isVideoCall;
  const GroupCallScreen(
      {super.key,
      required this.conferenceId,
      required this.conferenceName,
      required this.currentUser,
      required this.isVideoCall});

  @override
  State<GroupCallScreen> createState() => _GroupCallScreenState();
}

class _GroupCallScreenState extends State<GroupCallScreen>
    with SingleTickerProviderStateMixin {
  bool _isMuted = false;
  bool _isSpeakerOn = true;
  bool _isCameraOn = true;
  int _callDuration = 0;
  bool _isConnecting = true;
  bool _isInCall = false;
  List<Utilisateur> _participants = [];
  late AnimationController _pulseController;
  final List<String> _transcriptionHistory = [];

  @override
  void initState() {
    super.initState();
    _pulseController =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat();
    _loadParticipants();
    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        _isConnecting = false;
        _isInCall = true;
      });
      _startTimer();
      NotificationService.showNotification(
          title: '📹 Conférence en cours',
          body:
              '${_participants.length} participants dans ${widget.conferenceName}');
    });
  }

  void _loadParticipants() {
    final ids = ConferenceService.getParticipants(widget.conferenceId);
    _participants = ids
        .map((id) => AppService.getUser(id))
        .whereType<Utilisateur>()
        .toList();
  }

  void _startTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted && _isInCall) {
        setState(() => _callDuration++);
        return true;
      }
      return false;
    });
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _endCall() async {
    setState(() => _isInCall = false);
    if (_transcriptionHistory.isNotEmpty) {
      await AppService.addTranscription(Transcription(
          id: 'trans_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Appel - ${widget.conferenceName}',
          content: _transcriptionHistory.join('\n\n'),
          type: 'call',
          userId: widget.currentUser.id,
          atelierNom: 'Général',
          timestamp: DateTime.now()));
    }
    await ConferenceService.leaveConference(
        conferenceId: widget.conferenceId, userId: widget.currentUser.id);
    Navigator.pop(context);
    NotificationService.showNotification(
        title: '📹 Conférence terminée',
        body:
            '${widget.conferenceName} - Durée: ${_formatDuration(_callDuration)}');
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                Colors.blue.shade900,
                Colors.purple.shade800,
                Colors.indigo.shade900
              ])),
          child: Column(
            children: [
              Expanded(
                child: _isConnecting
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, child) => Transform.scale(
                                  scale: 1 + 0.1 * _pulseController.value,
                                  child: const CircleAvatar(
                                      radius: 60,
                                      backgroundColor: Colors.white30,
                                      child: Icon(Icons.people,
                                          size: 50, color: Colors.white))),
                            ),
                            const SizedBox(height: 24),
                            Text(widget.conferenceName,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            const Text('Connexion à la conférence...',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 16)),
                            const SizedBox(height: 8),
                            Text('${_participants.length} participant(s)',
                                style: const TextStyle(
                                    color: Colors.white54, fontSize: 14)),
                          ],
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(16),
                        child: _participants.length <= 1
                            ? Center(
                                child: _buildParticipantCard(
                                    _participants.isNotEmpty
                                        ? _participants.first
                                        : null))
                            : GridView.builder(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount:
                                            _participants.length <= 4 ? 2 : 3,
                                        crossAxisSpacing: 8,
                                        mainAxisSpacing: 8,
                                        childAspectRatio: 0.8),
                                itemCount: _participants.length,
                                itemBuilder: (context, index) =>
                                    _buildParticipantCard(_participants[index]),
                              ),
                      ),
              ),
              _buildCallControls(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildParticipantCard(Utilisateur? participant) {
    final isCurrentUser = participant?.id == widget.currentUser.id;
    return Container(
      decoration: BoxDecoration(
          color: Colors.grey.shade800.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color:
                  isCurrentUser ? Colors.blue.shade300 : Colors.grey.shade600,
              width: 2)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundImage:
                participant != null && participant.photoPath.isNotEmpty
                    ? FileImage(File(participant.photoPath))
                    : null,
            child: participant == null
                ? const Icon(Icons.person_off, color: Colors.grey)
                : participant.photoPath.isEmpty
                    ? Text(participant.prenom[0].toUpperCase(),
                        style:
                            const TextStyle(fontSize: 24, color: Colors.white))
                    : null,
          ),
          const SizedBox(height: 8),
          Text(
              participant != null
                  ? '${participant.prenom} ${participant.nom}'
                  : 'En attente...',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis),
          if (isCurrentUser)
            const Chip(
                label: Text('Moi',
                    style: TextStyle(fontSize: 10, color: Colors.white)),
                backgroundColor: Colors.blue),
          if (!widget.isVideoCall)
            const Icon(Icons.phone, color: Colors.green, size: 16),
        ],
      ),
    );
  }

  Widget _buildCallControls() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent])),
      child: Column(
        children: [
          if (_isInCall) ...[
            Text(_formatDuration(_callDuration),
                style: const TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 16)
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(
                  icon: _isMuted ? Icons.mic_off : Icons.mic,
                  onPressed: () => setState(() => _isMuted = !_isMuted),
                  color: _isMuted ? Colors.red : Colors.white),
              _buildControlButton(
                  icon: Icons.call_end,
                  onPressed: _endCall,
                  color: Colors.red,
                  size: 70),
              _buildControlButton(
                  icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                  onPressed: () => setState(() => _isSpeakerOn = !_isSpeakerOn),
                  color: _isSpeakerOn ? Colors.white : Colors.red),
              if (widget.isVideoCall)
                _buildControlButton(
                    icon: _isCameraOn ? Icons.videocam : Icons.videocam_off,
                    onPressed: () => setState(() => _isCameraOn = !_isCameraOn),
                    color: _isCameraOn ? Colors.white : Colors.red),
            ],
          ),
          const SizedBox(height: 8),
          Text('${_participants.length} participant(s)',
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildControlButton(
      {required IconData icon,
      required VoidCallback onPressed,
      Color color = Colors.white,
      double size = 55}) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.5), width: 2)),
          child: Icon(icon, color: color, size: size * 0.4)),
    );
  }
}
