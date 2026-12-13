import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/firestore_value.dart';
import '../models/assignment.dart';
import '../models/booking.dart';
import '../models/chat.dart';
import '../models/classroom_module.dart';
import '../models/course.dart';
import '../models/exam.dart';
import '../models/flashcard_deck.dart';
import '../models/message.dart';
import '../models/mock_exam.dart';
import '../models/review.dart';
import '../models/time_slot.dart';
import '../models/tutor_private_profile.dart';
import '../models/tutor_profile.dart';
import '../models/verification_request.dart';

class SlotAlreadyTakenException implements Exception {
  const SlotAlreadyTakenException([
    this.message = 'That slot was just taken. Please choose another one.',
  ]);

  final String message;

  @override
  String toString() => message;
}

class TutorPage {
  const TutorPage({required this.tutors, required this.lastDocument});

  final List<TutorProfile> tutors;
  final DocumentSnapshot<Map<String, dynamic>>? lastDocument;
}

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get users =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get tutors =>
      _firestore.collection('tutors');
  CollectionReference<Map<String, dynamic>> get bookings =>
      _firestore.collection('bookings');
  CollectionReference<Map<String, dynamic>> get courses =>
      _firestore.collection('courses');
  CollectionReference<Map<String, dynamic>> get modules =>
      _firestore.collection('modules');
  CollectionReference<Map<String, dynamic>> get assignments =>
      _firestore.collection('assignments');
  CollectionReference<Map<String, dynamic>> get exams =>
      _firestore.collection('exams');
  CollectionReference<Map<String, dynamic>> get flashcardDecks =>
      _firestore.collection('flashcard_decks');
  CollectionReference<Map<String, dynamic>> get mockExams =>
      _firestore.collection('mock_exams');
  CollectionReference<Map<String, dynamic>> get reviews =>
      _firestore.collection('reviews');
  CollectionReference<Map<String, dynamic>> get verificationRequests =>
      _firestore.collection('verification_requests');
  CollectionReference<Map<String, dynamic>> get chats =>
      _firestore.collection('chats');
  CollectionReference<Map<String, dynamic>> get messages =>
      _firestore.collection('messages');

  Future<TutorPage> fetchVerifiedTutors({
    int limit = AppConstants.catalogPageSize,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = tutors
        .where('verificationStatus', isEqualTo: 'verified')
        .limit(limit);
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }
    final QuerySnapshot<Map<String, dynamic>> snapshot = await query.get();
    final List<TutorProfile> items = snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              TutorProfile.fromMap(<String, dynamic>{
                ...doc.data(),
                'uid': doc.id,
              }),
        )
        .toList(growable: true);
    return TutorPage(
      tutors: items,
      lastDocument: snapshot.docs.isEmpty ? null : snapshot.docs.last,
    );
  }

  Future<TutorProfile?> fetchTutor(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot = await tutors
        .doc(uid)
        .get();
    final Map<String, dynamic>? data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return TutorProfile.fromMap(<String, dynamic>{...data, 'uid': uid});
  }

  Stream<List<TimeSlot>> watchSlots(String tutorId) {
    return tutors.doc(tutorId).snapshots().map((snapshot) {
      final Map<String, dynamic>? data = snapshot.data();
      if (data == null) return <TimeSlot>[];
      return TutorProfile.fromMap(<String, dynamic>{...data, 'uid': tutorId})
          .slots;
    });
  }

  Stream<List<Booking>> watchBookingsForStudent(String studentId) {
    return bookings
        .where('studentId', isEqualTo: studentId)
        .orderBy('slotStart', descending: true)
        .snapshots()
        .map(_bookingsFromSnapshot);
  }

  Stream<List<Booking>> watchBookingsForTutor(String tutorId) {
    return bookings
        .where('tutorId', isEqualTo: tutorId)
        .orderBy('slotStart', descending: true)
        .snapshots()
        .map(_bookingsFromSnapshot);
  }

  Stream<List<ClassroomModule>> watchModules(String tutorId) {
    return modules
        .where('tutorId', isEqualTo: tutorId)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    ClassroomModule.fromMap(<String, dynamic>{
                      ...doc.data(),
                      'id': doc.id,
                    }),
              )
              .toList(growable: true),
        );
  }

  Stream<List<Assignment>> watchAssignmentsForStudent(String studentId) {
    return assignments
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map(_assignmentsFromSnapshot);
  }

  Stream<List<Assignment>> watchAssignmentsForTutor(String tutorId) {
    return assignments
        .where('tutorId', isEqualTo: tutorId)
        .snapshots()
        .map(_assignmentsFromSnapshot);
  }

  Future<List<Assignment>> fetchAssignmentsForTutor(String tutorId) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await assignments
        .where('tutorId', isEqualTo: tutorId)
        .get();
    return _assignmentsFromSnapshot(snapshot);
  }

  Stream<List<Course>> watchCoursesForTutor(String tutorId) {
    return courses
        .where('tutorId', isEqualTo: tutorId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    Course.fromMap(<String, dynamic>{
                      ...doc.data(),
                      'id': doc.id,
                    }),
              )
              .toList(growable: true),
        );
  }

  Future<Course> createCourse({
    required String tutorId,
    required String title,
    required String description,
    required String subject,
  }) async {
    final DateTime now = DateTime.now();
    final DocumentReference<Map<String, dynamic>> ref = courses.doc();
    final Course course = Course(
      id: ref.id,
      tutorId: tutorId,
      title: title,
      description: description,
      subject: subject,
      createdAt: now,
      updatedAt: now,
    );
    await ref.set(course.toMap());
    return course;
  }

  Future<void> deleteModule(String moduleId) async {
    await modules.doc(moduleId).delete();
  }

  Future<void> updateModule(String moduleId, Map<String, dynamic> data) async {
    await modules.doc(moduleId).update(data);
  }

  Future<void> deleteCourse(String courseId) async {
    final WriteBatch batch = _firestore.batch();

    final QuerySnapshot<Map<String, dynamic>> modulesSnapshot = await modules
        .where('courseId', isEqualTo: courseId)
        .get();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in modulesSnapshot.docs) {
      batch.delete(doc.reference);
    }

    batch.delete(courses.doc(courseId));

    await batch.commit();
  }

  Future<void> deleteExam(String examId) async {
    // TODO: Clean up Cloudinary files if exam has attachments (future feature)
    await exams.doc(examId).delete();
  }

  Future<void> deleteAssignment(String assignmentId) async {
    // TODO: Clean up Cloudinary files if assignment has attachments
    await assignments.doc(assignmentId).delete();
  }

  Future<void> updateAssignmentsForGroup(
    List<String> ids,
    Map<String, dynamic> changes,
  ) async {
    if (ids.isEmpty) return;
    final WriteBatch batch = _firestore.batch();
    for (final String id in ids) {
      batch.update(assignments.doc(id), changes);
    }
    await batch.commit();
  }

  Future<void> deleteAssignmentsForGroup(List<String> ids) async {
    if (ids.isEmpty) return;
    final WriteBatch batch = _firestore.batch();
    for (final String id in ids) {
      batch.delete(assignments.doc(id));
    }
    await batch.commit();
  }

  Stream<List<Exam>> watchExams(String tutorId) {
    return exams
        .where('tutorId', isEqualTo: tutorId)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    Exam.fromMap(<String, dynamic>{
                      ...doc.data(),
                      'id': doc.id,
                    }),
              )
              .toList(growable: true),
        );
  }

  Stream<List<FlashcardDeck>> watchDecks(String ownerId) {
    return flashcardDecks
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    FlashcardDeck.fromMap(<String, dynamic>{
                      ...doc.data(),
                      'id': doc.id,
                    }),
              )
              .toList(growable: true),
        );
  }

  Stream<List<MockExam>> watchMockExams(String ownerId) {
    return mockExams
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    MockExam.fromMap(<String, dynamic>{
                      ...doc.data(),
                      'id': doc.id,
                    }),
              )
              .toList(growable: true),
        );
  }

  Future<void> saveTutorProfile(TutorProfile profile) {
    final Map<String, dynamic> data = <String, dynamic>{
      ...profile.toMap(),
      'meetingRoomInfo': FieldValue.delete(),
      'credentialUrls': FieldValue.delete(),
    };
    return tutors.doc(profile.uid).set(data, SetOptions(merge: true));
  }

  Future<TutorPrivateProfile?> fetchTutorPrivate(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _firestore
        .collection('tutor_private')
        .doc(uid)
        .get();
    final Map<String, dynamic>? data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return TutorPrivateProfile.fromMap(<String, dynamic>{...data, 'uid': uid});
  }

  Future<void> saveTutorPrivateProfile(TutorPrivateProfile profile) {
    return _firestore
        .collection('tutor_private')
        .doc(profile.uid)
        .set(profile.toMap(), SetOptions(merge: true));
  }

  Future<DocumentReference<Map<String, dynamic>>> addModule(
    ClassroomModule module,
  ) {
    final DocumentReference<Map<String, dynamic>> ref = modules.doc(
      module.id.isEmpty ? null : module.id,
    );
    return ref.set(module.copyWith(id: ref.id).toMap()).then((_) => ref);
  }

  Future<DocumentReference<Map<String, dynamic>>> addAssignment(
    Assignment assignment,
  ) {
    final DocumentReference<Map<String, dynamic>> ref = assignments.doc(
      assignment.id.isEmpty ? null : assignment.id,
    );
    return ref.set(assignment.copyWith(id: ref.id).toMap()).then((_) => ref);
  }

  Future<List<Assignment>> createAssignmentsForStudents({
    required String tutorId,
    required String tutorName,
    required List<({String uid, String name})> students,
    required String title,
    required String instructions,
    required DateTime dueDate,
    double? maxScore,
    String? attachmentUrl,
    String? attachmentType,
    String? courseId,
    String? moduleId,
  }) async {
    if (students.isEmpty) {
      throw ArgumentError('At least one student is required.');
    }
    final WriteBatch batch = _firestore.batch();
    final List<Assignment> created = <Assignment>[];
    for (final ({String uid, String name}) student in students) {
      final DocumentReference<Map<String, dynamic>> ref = assignments.doc();
      final Assignment assignment = Assignment(
        id: ref.id,
        tutorId: tutorId,
        studentId: student.uid,
        studentName: student.name,
        title: title,
        instructions: instructions,
        dueDate: dueDate,
        maxScore: maxScore ?? 10,
        status: AssignmentStatus.assigned,
        attachmentUrl: attachmentUrl,
        attachmentType: attachmentType,
        courseId: courseId,
        moduleId: moduleId,
      );
      batch.set(ref, assignment.toMap());
      created.add(assignment);
    }
    await batch.commit();
    return created;
  }

  Future<List<({String uid, String name})>> fetchStudentsForTutor(
    String tutorId,
  ) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await bookings
        .where('tutorId', isEqualTo: tutorId)
        .get();
    final Map<String, String> names = <String, String>{};
    final Map<String, DateTime> latestSlotStart = <String, DateTime>{};
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      final Booking booking = Booking.fromMap(<String, dynamic>{
        ...doc.data(),
        'id': doc.id,
      });
      final DateTime? previous = latestSlotStart[booking.studentId];
      if (previous == null || booking.slotStart.isAfter(previous)) {
        latestSlotStart[booking.studentId] = booking.slotStart;
        names[booking.studentId] = booking.studentName;
      }
    }
    final List<({String uid, String name})> students = names.entries
        .map(
          (MapEntry<String, String> entry) =>
              (uid: entry.key, name: entry.value),
        )
        .toList(growable: false);
    students.sort(
      (({String uid, String name}) a, ({String uid, String name}) b) =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return students;
  }

  Future<DocumentReference<Map<String, dynamic>>> addExam(Exam exam) {
    final DocumentReference<Map<String, dynamic>> ref = exams.doc(
      exam.id.isEmpty ? null : exam.id,
    );
    return ref.set(exam.copyWith(id: ref.id).toMap()).then((_) => ref);
  }

  Future<DocumentReference<Map<String, dynamic>>> addDeck(FlashcardDeck deck) {
    final DocumentReference<Map<String, dynamic>> ref = flashcardDecks.doc(
      deck.id.isEmpty ? null : deck.id,
    );
    return ref.set(deck.copyWith(id: ref.id).toMap()).then((_) => ref);
  }

  Future<DocumentReference<Map<String, dynamic>>> addMockExam(
    MockExam mockExam,
  ) {
    final DocumentReference<Map<String, dynamic>> ref = mockExams.doc(
      mockExam.id.isEmpty ? null : mockExam.id,
    );
    return ref.set(mockExam.copyWith(id: ref.id).toMap()).then((_) => ref);
  }

  Future<void> updateAssignment(
    String assignmentId,
    Map<String, dynamic> changes,
  ) {
    return assignments.doc(assignmentId).update(changes);
  }

  Future<void> updateExam(String examId, Map<String, dynamic> changes) {
    return exams.doc(examId).update(changes);
  }

  Future<void> updateDeck(String deckId, FlashcardDeck deck) {
    return flashcardDecks.doc(deckId).set(deck.toMap());
  }

  Future<void> updateMockExam(String mockId, MockExam exam) {
    return mockExams.doc(mockId).set(exam.toMap());
  }

  Future<Booking> confirmSimulatedBooking({
    required String studentId,
    required String tutorId,
    required String slotId,
    required String studentName,
    required String tutorName,
    required String subject,
    required DateTime slotStart,
    required DateTime slotEnd,
    required OnlineSession onlineSession,
    required double subtotal,
    double commissionRate = AppConstants.defaultCommissionRate,
  }) async {
    final DocumentReference<Map<String, dynamic>> bookingRef = bookings.doc();
    final DocumentReference<Map<String, dynamic>> tutorRef = tutors.doc(
      tutorId,
    );
    final DateTime now = DateTime.now();
    final CommissionBreakdown money = AppConstants.calculateCommission(
      subtotal,
      commissionRate,
    );

    final Booking booking = Booking(
      id: bookingRef.id,
      studentId: studentId,
      tutorId: tutorId,
      tutorName: tutorName,
      studentName: studentName,
      subject: subject,
      slotStart: slotStart,
      slotEnd: slotEnd,
      status: BookingStatus.confirmed,
      onlineSession: onlineSession,
      subtotal: money.subtotal,
      commissionRate: money.commissionRate,
      commissionAmount: money.commissionAmount,
      totalCharged: money.totalCharged,
      tutorPayout: money.tutorPayout,
      paymentMode: AppConstants.paymentMode,
      createdAt: now,
    );
    try {
      await _firestore.runTransaction<void>((Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> tutorSnapshot =
            await transaction.get(tutorRef);
        final Map<String, dynamic>? tutorData = tutorSnapshot.data();
        if (!tutorSnapshot.exists || tutorData == null) {
          throw const SlotAlreadyTakenException(
            'Tutor is no longer available.',
          );
        }
        final TutorProfile profile = TutorProfile.fromMap(<String, dynamic>{
          ...tutorData,
          'uid': tutorId,
        });
        final int index = profile.slots.indexWhere(
          (TimeSlot slot) => slot.id == slotId,
        );
        if (index < 0) {
          throw const SlotAlreadyTakenException('That slot no longer exists.');
        }
        final TimeSlot slot = profile.slots[index];
        if (slot.bookedBy != null || !slot.start.isAfter(now)) {
          throw const SlotAlreadyTakenException('That slot was just taken.');
        }

        final List<TimeSlot> updatedSlots = List<TimeSlot>.from(profile.slots);
        updatedSlots[index] = slot.copyWith(bookedBy: studentId);
        transaction.update(tutorRef, <String, dynamic>{
          'slots': updatedSlots
              .map((TimeSlot item) => item.toMap())
              .toList(growable: false),
        });
        transaction.set(bookingRef, booking.toMap());
      });
    } on Object catch (_) {
      rethrow;
    }

    return booking;
  }

  Future<void> cancelBooking(
    Booking booking, {
    required String cancelledBy,
    required String reason,
    String note = '',
  }) async {
    final DocumentReference<Map<String, dynamic>> bookingRef = bookings.doc(
      booking.id,
    );
    final DocumentReference<Map<String, dynamic>> tutorRef = tutors.doc(
      booking.tutorId,
    );

    await _firestore.runTransaction<void>((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> tutorSnapshot =
          await transaction.get(tutorRef);
      final Map<String, dynamic>? tutorData = tutorSnapshot.data();

      if (tutorData != null) {
        final TutorProfile profile = TutorProfile.fromMap(<String, dynamic>{
          ...tutorData,
          'uid': booking.tutorId,
        });
        final int index = profile.slots.indexWhere(
          (TimeSlot slot) =>
              slot.bookedBy == booking.studentId &&
              slot.start.isAtSameMomentAs(booking.slotStart),
        );
        if (index >= 0) {
          final List<TimeSlot> updatedSlots = List<TimeSlot>.from(
            profile.slots,
          );
          updatedSlots[index] = updatedSlots[index].copyWith(
            bookedBy: null,
            lockedBy: null,
            lockExpiresAt: null,
          );
          transaction.update(tutorRef, <String, dynamic>{
            'slots': updatedSlots
                .map((TimeSlot slot) => slot.toMap())
                .toList(growable: false),
          });
        }
      }

      transaction.update(bookingRef, <String, dynamic>{
        'status': BookingStatus.cancelled.value,
        'cancelledBy': cancelledBy,
        'cancellationReason': reason,
        'cancellationNote': note,
        'cancelledAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> completeBooking(Booking booking) {
    return bookings.doc(booking.id).update(<String, dynamic>{
      'status': BookingStatus.completed.value,
      'completedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> submitReview({
    required Booking booking,
    required int stars,
    required String comment,
  }) async {
    final DocumentReference<Map<String, dynamic>> tutorRef = tutors.doc(
      booking.tutorId,
    );

    try {
      await _firestore.runTransaction<void>((Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> tutorSnapshot =
            await transaction.get(tutorRef);
        final Map<String, dynamic>? tutorData = tutorSnapshot.data();
        final double oldRating = doubleFrom(tutorData?['rating'], 0);
        final int oldCount = intFrom(tutorData?['ratingCount'], 0);

        transaction.set(reviews.doc(booking.id), <String, dynamic>{
          'bookingId': booking.id,
          'studentId': booking.studentId,
          'studentName': booking.studentName,
          'tutorId': booking.tutorId,
          'stars': stars,
          'comment': comment.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(tutorRef, <String, dynamic>{
          'rating': ((oldRating * oldCount) + stars) / (oldCount + 1),
          'ratingCount': oldCount + 1,
          'lastReviewId': booking.id,
        });
      });
    } catch (error) {
      debugPrint('[REVIEW] submitReview failed: $error');
      rethrow;
    }
  }

  Future<Review?> fetchReviewForBooking(String bookingId) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot = await reviews
        .doc(bookingId)
        .get();
    final Map<String, dynamic>? data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return Review.fromMap(bookingId, data);
  }

  Stream<List<Review>> watchReviewsForTutor(String tutorId) {
    return reviews
        .where('tutorId', isEqualTo: tutorId)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map(_reviewsFromSnapshot);
  }

  Future<void> rescheduleBooking({
    required Booking booking,
    required String newSlotId,
    required DateTime newStart,
    required DateTime newEnd,
    required String reason,
    required String note,
  }) async {
    final DocumentReference<Map<String, dynamic>> bookingRef = bookings.doc(
      booking.id,
    );
    final DocumentReference<Map<String, dynamic>> tutorRef = tutors.doc(
      booking.tutorId,
    );

    await _firestore.runTransaction<void>((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> tutorSnapshot =
          await transaction.get(tutorRef);
      final Map<String, dynamic>? tutorData = tutorSnapshot.data();
      if (!tutorSnapshot.exists || tutorData == null) {
        throw const SlotAlreadyTakenException('Tutor is no longer available.');
      }
      final TutorProfile profile = TutorProfile.fromMap(<String, dynamic>{
        ...tutorData,
        'uid': booking.tutorId,
      });
      final List<TimeSlot> updatedSlots = List<TimeSlot>.from(profile.slots);
      final int newIndex = updatedSlots.indexWhere(
        (TimeSlot slot) => slot.id == newSlotId,
      );
      if (newIndex < 0) {
        throw const SlotAlreadyTakenException('That slot no longer exists.');
      }
      final TimeSlot newSlot = updatedSlots[newIndex];
      final DateTime now = DateTime.now();
      if (newSlot.bookedBy != null || !newSlot.start.isAfter(now)) {
        throw const SlotAlreadyTakenException('That slot was just taken.');
      }

      final int oldIndex = updatedSlots.indexWhere(
        (TimeSlot slot) =>
            slot.bookedBy == booking.studentId &&
            slot.start.isAtSameMomentAs(booking.slotStart),
      );
      if (oldIndex >= 0) {
        updatedSlots[oldIndex] = updatedSlots[oldIndex].copyWith(
          bookedBy: null,
          lockedBy: null,
          lockExpiresAt: null,
        );
      }
      updatedSlots[newIndex] = newSlot.copyWith(
        lockedBy: null,
        lockExpiresAt: null,
        bookedBy: booking.studentId,
      );

      transaction.update(tutorRef, <String, dynamic>{
        'slots': updatedSlots
            .map((TimeSlot item) => item.toMap())
            .toList(growable: false),
      });
      transaction.update(bookingRef, <String, dynamic>{
        'slotStart': dateTimeToFirestore(newStart),
        'slotEnd': dateTimeToFirestore(newEnd),
        'status': BookingStatus.confirmed.value,
        'rescheduleReason': reason,
        'rescheduleNote': note,
        'rescheduledAt': FieldValue.serverTimestamp(),
        'previousSlotStart': Timestamp.fromDate(booking.slotStart),
      });
    });
  }

  Future<void> requestTutorVerification(
    TutorProfile profile,
    String recipientEmail, {
    String? idDocumentUrl,
    String? idDocumentType,
    String? idDocumentPublicId,
  }) {
    final Map<String, dynamic> data = <String, dynamic>{
      'uid': profile.uid,
      'displayName': profile.displayName,
      'recipientEmail': recipientEmail,
      'subjects': profile.subjectsList,
      'languages': profile.languages,
      'headline': profile.headline,
      'hourlyRate': profile.hourlyRate,
      'bio': profile.bio,
      'status': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (idDocumentUrl != null) data['idDocumentUrl'] = idDocumentUrl;
    if (idDocumentType != null) data['idDocumentType'] = idDocumentType;
    if (idDocumentPublicId != null) {
      data['idDocumentPublicId'] = idDocumentPublicId;
    }
    return verificationRequests
        .doc(profile.uid)
        .set(data, SetOptions(merge: true));
  }

  Future<VerificationRequest?> fetchVerificationRequest(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await verificationRequests.doc(uid).get();
    if (!doc.exists) return null;
    return VerificationRequest.fromMap(<String, dynamic>{
      ...?doc.data(),
      'uid': doc.id,
    });
  }

  Stream<List<VerificationRequest>> watchPendingVerificationRequests() {
    return verificationRequests
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    VerificationRequest.fromMap(<String, dynamic>{
                      ...doc.data(),
                      'uid': doc.id,
                    }),
              )
              .toList(growable: false),
        );
  }

  Stream<List<VerificationRequest>> watchAllVerificationRequests() {
    return verificationRequests
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    VerificationRequest.fromMap(<String, dynamic>{
                      ...doc.data(),
                      'uid': doc.id,
                    }),
              )
              .toList(growable: false),
        );
  }

  Future<void> reviewVerificationRequest({
    required String requestId,
    required String tutorUid,
    required String adminUid,
    required bool approved,
  }) async {
    final WriteBatch batch = _firestore.batch();
    batch.update(verificationRequests.doc(requestId), <String, dynamic>{
      'status': approved ? 'approved' : 'rejected',
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(tutors.doc(tutorUid), <String, dynamic>{
      'verificationStatus': approved ? 'verified' : 'rejected',
    });
    await batch.commit();
  }

  /// Re-opens a reviewed application. Rules whitelist keeps keys in place,
  /// hence null rather than FieldValue.delete().
  Future<void> revokeVerification({
    required String requestId,
    required String tutorUid,
    required String adminUid,
  }) async {
    final WriteBatch batch = _firestore.batch();
    batch.update(verificationRequests.doc(requestId), <String, dynamic>{
      'status': 'pending',
      'reviewedBy': null,
      'reviewedAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(tutors.doc(tutorUid), <String, dynamic>{
      'verificationStatus': 'pending',
    });
    await batch.commit();
  }

  List<Booking> _bookingsFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              Booking.fromMap(<String, dynamic>{...doc.data(), 'id': doc.id}),
        )
        .toList(growable: true);
  }

  List<Review> _reviewsFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              Review.fromMap(doc.id, doc.data()),
        )
        .toList(growable: true);
  }

  List<Assignment> _assignmentsFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              Assignment.fromMap(<String, dynamic>{
                ...doc.data(),
                'id': doc.id,
              }),
        )
        .toList(growable: true);
  }

  Stream<List<Chat>> watchChatsForUser(String uid) {
    return chats
        .where('participants', arrayContains: uid)
        .snapshots()
        .map(_chatsFromSnapshot);
  }

  Stream<List<Message>> watchMessagesForChat(
    String chatId,
    String uid, {
    int limit = 30,
  }) {
    return messages
        .where('chatId', isEqualTo: chatId)
        .where('participants', arrayContains: uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(_messagesFromSnapshot);
  }

  Future<void> ensureChat({
    required String myUid,
    required String myName,
    String? myAvatar,
    required String peerUid,
    required String peerName,
    String? peerAvatar,
  }) {
    final String chatId = Chat.idFor(myUid, peerUid);
    final List<String> participants = <String>[myUid, peerUid]..sort();
    final Map<String, String> names = <String, String>{
      myUid: myName,
      peerUid: peerName,
    };
    final Map<String, String> avatars = <String, String>{};
    if (myAvatar != null && myAvatar.isNotEmpty) {
      avatars[myUid] = myAvatar;
    }
    if (peerAvatar != null && peerAvatar.isNotEmpty) {
      avatars[peerUid] = peerAvatar;
    }
    return chats.doc(chatId).set(<String, dynamic>{
      'chatId': chatId,
      'participants': participants,
      'names': names,
      'avatars': avatars,
    }, SetOptions(merge: true));
  }

  Future<void> sendMessage({
    required String chatId,
    required List<String> participants,
    required String senderId,
    required String text,
  }) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Message text cannot be empty.');
    }
    final String collapsed = trimmed.replaceAll(RegExp(r'\s+'), ' ');
    final String preview = collapsed.length > 120
        ? '${collapsed.substring(0, 120)}…'
        : collapsed;
    final DocumentReference<Map<String, dynamic>> messageRef = messages.doc();
    final DocumentReference<Map<String, dynamic>> chatRef = chats.doc(chatId);

    await _firestore.runTransaction<void>((Transaction transaction) async {
      transaction.set(messageRef, <String, dynamic>{
        'chatId': chatId,
        'participants': participants,
        'senderId': senderId,
        'text': trimmed,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(chatRef, <String, dynamic>{
        'chatId': chatId,
        'participants': participants,
        'lastMessage': preview,
        'lastSenderId': senderId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> markChatRead(String chatId, String uid) {
    return chats.doc(chatId).set(<String, dynamic>{
      'lastReadAt': <String, dynamic>{uid: FieldValue.serverTimestamp()},
    }, SetOptions(merge: true));
  }

  List<Chat> _chatsFromSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final List<Chat> items = snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              Chat.fromMap(<String, dynamic>{
                ...doc.data(),
                'chatId': stringFrom(doc.data()['chatId'], doc.id),
              }),
        )
        .toList(growable: true);
    items.sort((Chat a, Chat b) {
      final DateTime aTime =
          a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final DateTime bTime =
          b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return items;
  }

  List<Message> _messagesFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              Message.fromMap(<String, dynamic>{...doc.data(), 'id': doc.id}),
        )
        .toList(growable: false);
  }
}
