// lib/core/constants/app_strings.dart

/// Centralized copy for Harry. Keeping strings here (rather than scattered
/// inline literals) makes future localization and consistent voice/tone
/// changes a one-file edit instead of a grep-and-replace across widgets.
class AppStrings {
  AppStrings._();

  // ── App identity ────────────────────────────────────────────────────────
  static const appName = 'Harry';
  static const appTagline = 'Your AI Life Companion';

  // ── Auth ────────────────────────────────────────────────────────────────
  static const welcomeTitle = 'Welcome to Harry';
  static const welcomeSubtitle = 'Your AI life companion';
  static const signInTitle = 'Sign In';
  static const signUpTitle = 'Create Account';
  static const emailLabel = 'Email';
  static const emailHint = 'you@example.com';
  static const passwordLabel = 'Password';
  static const passwordHint = '••••••••';
  static const fullNameLabel = 'Full Name';
  static const fullNameHint = 'John Doe';
  static const signInButton = 'Sign In';
  static const signUpButton = 'Create Account';
  static const switchToSignUp = "Don't have an account? Sign Up";
  static const switchToSignIn = 'Already have an account? Sign In';
  static const signOutLabel = 'Sign Out';

  // Auth error fallbacks (used when Supabase doesn't give a friendly message)
  static const authGenericSignInError = 'Sign in failed. Please try again.';
  static const authGenericSignUpError = 'Sign up failed. Please try again.';
  static const authNotAuthenticated = 'Not authenticated';
  static const authConnectionError = 'Connection error. Please retry.';

  // ── Onboarding ──────────────────────────────────────────────────────────
  static const onboardingGreeting = 'Hey there 👋';
  static const onboardingNamePrompt = "I'm Harry.\nWhat should I call you?";
  static const onboardingNameHelper =
      "I'll use this to personalize everything for you.";
  static const onboardingGoalsTitle = 'What are your main goals?';
  static const onboardingGoalsSubtitle =
      'Pick all that apply. Harry will focus on these.';
  static const onboardingStudyCareerTitle = 'Study & Career Focus';
  static const onboardingStudyCareerSubtitle =
      "Help Harry understand what you're working toward.";
  static const onboardingRoutineTitle = 'Your Daily Rhythm';
  static const onboardingRoutineSubtitle =
      'Harry uses this to schedule tasks at the right time.';
  static const onboardingReadyTitle = "You're all set!";
  static const onboardingReadySubtitle =
      'Harry is ready to be your companion, coach, and second brain.';
  static const onboardingContinueButton = 'Continue';
  static const onboardingStartButton = 'Start with Harry ✨';
  static const onboardingBackButton = 'Back';

  // ── Dashboard ───────────────────────────────────────────────────────────
  static const dashboardGreetingMorning = 'Good morning';
  static const dashboardGreetingAfternoon = 'Good afternoon';
  static const dashboardGreetingEvening = 'Good evening';
  static const dashboardChatCta = 'Chat with Harry';
  static const dashboardNextUp = 'NEXT UP';
  static const dashboardThisWeek = 'This Week';
  static const dashboardWorldAwareness = 'World Awareness';
  static const dashboardStartNow = 'Start now';
  static const dashboardReschedule = 'Reschedule';

  // ── Chat ────────────────────────────────────────────────────────────────
  static const chatOnlineLabel = 'online';
  static const chatInputHint = 'Message Harry...';
  static const chatSuggestionPlan = '📋 Plan my day';
  static const chatSuggestionWater = '💧 Log water';
  static const chatSuggestionGoals = '🎯 Check goals';
  static const chatSuggestionStudy = '📚 Study plan';

  // ── Planner ─────────────────────────────────────────────────────────────
  static const plannerTitle = "Today's Plan";
  static const plannerEmptyTitle = 'No tasks for today';
  static const plannerEmptySubtitle =
      'Tap ✨ to let Harry generate your plan';
  static const plannerNewTaskTitle = 'New Task';
  static const plannerTaskPlaceholder = 'What needs to be done?';
  static const plannerAddTaskButton = 'Add Task';
  static const plannerDeleteTask = 'Delete task';
  static const plannerCarryForward = 'Carry forward to tomorrow';
  static const plannerRegenerateTooltip = 'Regenerate plan with Harry';

  // ── Health ──────────────────────────────────────────────────────────────
  static const healthTitle = 'Health';
  static const healthWellnessScore = 'WELLNESS SCORE';
  static const healthGreatDay = 'Great day!';
  static const healthOnTrack = 'On track';
  static const healthNeedsAttention = 'Needs attention';
  static const healthWaterIntake = 'Water Intake';
  static const healthSleepLabel = 'Sleep';
  static const healthMoodLabel = 'Mood';
  static const healthExerciseLabel = 'Exercise';
  static const healthLogButton = 'Log';
  static const healthHabitsSection = 'HABITS';
  static const healthNoHabits =
      'No habits yet. Ask Harry to help you build some!';
  static const healthSleepDialogTitle = 'Sleep Last Night';
  static const healthMoodDialogTitle = 'How are you feeling?';
  static const healthExerciseDialogTitle = 'Log Exercise';

  // ── Study ───────────────────────────────────────────────────────────────
  static const studyTitle = 'Study';
  static const studyThisWeek = 'THIS WEEK';
  static const studySubjectsSection = 'SUBJECTS';
  static const studyNoSubjects = 'No subjects yet. Tap + to add one.';
  static const studyUpcomingAssignments = 'UPCOMING ASSIGNMENTS';
  static const studyAddSubjectTitle = 'Add Subject';
  static const studySubjectNameHint = 'Subject name (e.g. Data Structures)';
  static const studySetExamDate = 'Set exam date (optional)';
  static const studyDoneButton = 'Done';
  static const studyStartButton = '▶ Study';
  static const studyStopButton = '⏹ Stop';

  // ── Career ──────────────────────────────────────────────────────────────
  static const careerTitle = 'Career';
  static const careerSkillsTab = 'Skills';
  static const careerProjectsTab = 'Projects';
  static const careerApplicationsTab = 'Applications';
  static const careerProfileStrength = 'PROFILE STRENGTH';
  static const careerExcellent = 'Excellent';
  static const careerGood = 'Good';
  static const careerNeedsWork = 'Needs work';
  static const careerNoProjects = 'No projects yet. Add your work!';

  // ── Goals ───────────────────────────────────────────────────────────────
  static const goalsTitle = 'Goals';
  static const goalsActiveSection = 'ACTIVE GOALS';
  static const goalsCompletedSection = 'COMPLETED';
  static const goalsEmptyTitle = 'No goals yet';
  static const goalsEmptySubtitle =
      'Tell Harry your goals or add them manually.';
  static const goalsOverdue = 'Overdue';
  static const goalsDueToday = 'Due today';

  // ── Memory ──────────────────────────────────────────────────────────────
  static const memoryTitle = "Harry's Memory";
  static const memorySearchHint = 'Search memories...';
  static const memoryEmptyPrompt =
      'Search what Harry remembers about you';

  // ── Analytics ───────────────────────────────────────────────────────────
  static const analyticsTitle = 'Analytics';
  static const analyticsWeekTab = 'Week';
  static const analyticsTrendsTab = 'Trends';
  static const analyticsScoresTab = 'Scores';
  static const analyticsDailyCompletion = 'Daily Task Completion';
  static const analyticsStudyMinutes = 'Study Minutes per Day';
  static const analyticsWellnessTrend = 'Wellness Score — 30 Days';
  static const analyticsSleepQuality = 'Sleep Quality — 30 Days';
  static const analyticsWeekScores = "This Week's Scores";
  static const analyticsWeeklyTotals = 'Weekly Totals';

  // ── Settings ────────────────────────────────────────────────────────────
  static const settingsTitle = 'Settings';
  static const settingsAccountSection = 'Account';
  static const settingsHarryAiSection = 'Harry AI';
  static const settingsDataSection = 'Data';
  static const settingsEditProfile = 'Edit Profile';
  static const settingsNotifications = 'Notification Preferences';
  static const settingsAppearance = 'Appearance';
  static const settingsPersona = "Harry's Persona";
  static const settingsViewMemories = 'View Memories';
  static const settingsClearMemories = 'Clear All Memories';
  static const settingsClearMemoriesConfirm =
      'Harry will forget everything about you. This cannot be undone.';
  static const settingsExportData = 'Export My Data';
  static const settingsPrivacyPolicy = 'Privacy Policy';
  static const settingsCancel = 'Cancel';
  static const settingsClear = 'Clear';

  // ── Generic ─────────────────────────────────────────────────────────────
  static const genericCancel = 'Cancel';
  static const genericSave = 'Save';
  static const genericDelete = 'Delete';
  static const genericRetry = 'Retry';
  static const genericLoading = 'Loading...';
  static const genericError = 'Something went wrong';
  static const genericOffline =
      "Harry is offline. Your message is saved and will be sent when connected.";
}