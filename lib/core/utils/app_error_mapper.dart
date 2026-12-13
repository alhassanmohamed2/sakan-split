import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AppErrorMapper {
  const AppErrorMapper._();

  static String toUserMessage(Object error, {required bool isArabic}) {
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-email' => isArabic
            ? 'صيغة البريد الإلكتروني غير صحيحة.'
            : 'Please enter a valid email address.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => isArabic
            ? 'البريد الإلكتروني أو كلمة المرور غير صحيحة.'
            : 'Incorrect email or password. Please try again.',
        'email-already-in-use' => isArabic
            ? 'هذا البريد مسجل بالفعل. جرب تسجيل الدخول.'
            : 'This email is already registered. Try signing in instead.',
        'weak-password' => isArabic
            ? 'كلمة المرور ضعيفة (يجب أن تكون 6 أحرف على الأقل).'
            : 'Password is too weak (use at least 6 characters).',
        'network-request-failed' => isArabic
            ? 'تحقق من اتصالك بالإنترنت وحاول مرة أخرى.'
            : 'Network connection failed. Check your internet and try again.',
        'operation-not-allowed' => isArabic
            ? 'طريقة تسجيل الدخول هذه غير مفعلة في إعدادات Firebase.'
            : 'This sign-in method is not enabled in Firebase Console.',
        'too-many-requests' => isArabic
            ? 'محاولات كثيرة جداً. انتظر قليلاً ثم حاول مجدداً.'
            : 'Too many attempts. Please wait a moment and try again.',
        _ => error.message ??
            (isArabic ? 'حدث خطأ في المصادقة.' : 'Authentication failed.'),
      };
    }

    if (error is GoogleSignInException) {
      return isArabic
          ? 'تعذر تسجيل الدخول بحساب جوجل. تأكد من تفعيل Google وSHA-1 في Firebase.'
          : 'Google Sign-In failed. Ensure Google Auth and SHA-1 are enabled in Firebase.';
    }

    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' => isArabic
            ? 'ليس لديك صلاحية لتنفيذ هذا الإجراء.'
            : 'You do not have permission to perform this action.',
        'unavailable' => isArabic
            ? 'الخدمة غير متاحة مؤقتاً. سيتم الحفظ والمزامنة تلقائياً عند عودة الاتصال.'
            : 'Service temporarily offline. Changes will sync when back online.',
        'not-found' => isArabic
            ? 'لم يتم العثور على البيانات المطلوبة.'
            : 'The requested record could not be found.',
        _ => error.message ??
            (isArabic ? 'حدث خطأ أثناء الاتصال بالخادم.' : 'Database error occurred.'),
      };
    }

    return isArabic
        ? 'حدث خطأ غير متوقع. حاول مرة أخرى.'
        : 'Something went wrong. Please try again.';
  }
}
