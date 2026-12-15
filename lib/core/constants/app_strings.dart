class AppStrings {
  const AppStrings._();

  static const signIn = 'Sign in';
  static const signInToContinue = 'Sign in to continue';
  static const username = 'Username';
  static const password = 'Password';
  static const loginFailed = 'Login failed';
  static const usernamePasswordRequired = 'Username and password are required.';
  static const deviceId = 'face-kiosk';

  static const attendanceKiosk = 'Attendance Kiosk';
  static const attendanceDescription = 'Use Face ID to record attendance or register an employee.';
  static const attendance = 'Attendance';
  static const registerFaceId = 'Register Face ID';
  static const attendanceScanInstruction = 'Look at the camera to scan your face';
  static const cameraUnavailable = 'Camera unavailable';
  static const faceInitializationFailed = 'Unable to initialize face detection.';
  static const cameraInitializationFailed = 'Unable to initialize the camera.';
  static const faceNotRecognized = 'Face not recognized.';
  static const attendanceSuccess = 'Attendance recorded successfully.';
  static const checkInSuccess = 'Check-in recorded successfully.';
  static const checkOutSuccess = 'Check-out recorded successfully.';
  static const checkInTitle = 'Check In';
  static const checkOutTitle = 'Check Out';
  static const outsideAttendanceHours =
      'Attendance is only allowed between 8:00 AM and 11:59 PM.';
  static const noOpenCheckInFound = 'No open check-in found for today.';
  static const missingEmployeeUid =
      'Employee UID is missing. Please sync employees and try again.';
  static const recordingAttendance = 'Recording attendance...';
  static const success = 'Success';
  static const failed = 'Failed';
  static const ok = 'OK';
  static const back = 'Back';
  static const anotherEmployee = 'Another Employee';

  static const enterEmployeeId = 'Enter Employee ID';
  static const employeeId = 'Employee ID';
  static const employeesList = 'Employees';
  static const noEmployeesFound = 'No employees found.';
  static const employeeNotFound = 'Employee not found.';
  static const employeeAlreadyHasFaceId =
      'This employee already has a registered Face ID.';
  static const continueText = 'Continue';
  static const captureFaceId = 'Capture Face ID';
  static const faceIdRegistered = 'Face ID registered';
  static const faceAlreadyRegistered = 'This face is already registered to another employee.';
  static const invalidEmployeeId = 'Invalid employee ID.';
  static const registrationComplete = 'Registration completed successfully';
  static const faceRegistrationSuccessTitle = 'Registration Successful';
  static const faceRegistrationSuccessMessage =
      'Face ID has been registered successfully.';
  static const checkIn = 'Check In';
  static const goToAttendance = 'Go to Attendance';
  static const registrationFailed = 'Registration failed';
  static const saving = 'Saving...';

  static const faceServiceNotInitialized = 'Face ID service is not initialized.';
  static const noFaceDetected = 'No face detected.';
  static const oneFaceRequired = 'Only one face must be visible.';
  static const tokenMissing = 'Login response did not contain a token.';
}
