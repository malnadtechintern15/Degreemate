import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

String hashPassword(String raw) {
  return sha256.convert(utf8.encode(raw)).toString();
}

Future<void> seedDatabase(Database db) async {
  // 1. Default Student Account (Demo: student@degreemate.edu / Student@123)
  await db.insert('users', {
    'id': 1,
    'full_name': 'Aarav Patel',
    'email': 'student@degreemate.edu',
    'roll_number': 'BCA2026001',
    'course_id': 1,
    'semester_id': 1,
    'password_hash': hashPassword('Student@123'),
    'created_at': DateTime.now().toIso8601String(),
  });

  // 2. Courses (BCA, B.Com, BBA, BA, B.Sc)
  const courses = [
    {
      'id': 1,
      'course_code': 'BCA',
      'course_name': 'Bachelor of Computer Applications',
      'description':
          'Undergraduate degree focusing on programming, data structures, databases, networking, and modern software development.',
      'duration_years': 3,
      'total_semesters': 6,
    },
    {
      'id': 2,
      'course_code': 'BCOM',
      'course_name': 'Bachelor of Commerce (B.Com)',
      'description':
          'Comprehensive commerce program covering financial accounting, corporate law, taxation, auditing, and economics.',
      'duration_years': 3,
      'total_semesters': 6,
    },
    {
      'id': 3,
      'course_code': 'BBA',
      'course_name': 'Bachelor of Business Administration',
      'description':
          'Management curriculum covering organizational behavior, marketing strategy, HR, finance, and entrepreneurship.',
      'duration_years': 3,
      'total_semesters': 6,
    },
    {
      'id': 4,
      'course_code': 'BA',
      'course_name': 'Bachelor of Arts',
      'description':
          'Liberal arts degree across English literature, economics, political science, sociology, and psychology.',
      'duration_years': 3,
      'total_semesters': 6,
    },
    {
      'id': 5,
      'course_code': 'BSC',
      'course_name': 'Bachelor of Science (B.Sc)',
      'description':
          'Core sciences program covering calculus, linear algebra, classical & quantum physics, and applied statistics.',
      'duration_years': 3,
      'total_semesters': 6,
    },
  ];
  for (final c in courses) {
    await db.insert('courses', c);
  }

  // 3. Semesters (1..6 for each course)
  final semesterFocus = <int, List<String>>{
    1: [
      'Computing Fundamentals & C Programming',
      'Data Structures & Object-Oriented Programming',
      'Database Management & Operating Systems',
      'Web Technologies & Java Programming',
      'Software Engineering & Computer Networks',
      'Cloud Computing & Capstone Project',
    ],
    2: [
      'Financial Accounting & Business Organization',
      'Corporate Accounting & Business Economics',
      'Cost Accounting & Mercantile Law',
      'Income Tax & Auditing Principles',
      'Financial Management & GST',
      'International Finance & E-Commerce',
    ],
    3: [
      'Principles of Management & Microeconomics',
      'Organizational Behavior & Business Statistics',
      'Marketing Management & Human Resources',
      'Operations Management & Business Research',
      'Strategic Management & Entrepreneurship',
      'Business Ethics & Global Trade',
    ],
    4: [
      'Classical Literature & Political Theory',
      'Modern English Prose & Microeconomics',
      'Indian Economy & Comparative Politics',
      'Sociology & Developmental Psychology',
      'Literary Criticism & Public Administration',
      'Research Methodology & World History',
    ],
    5: [
      'Differential Calculus & Classical Mechanics',
      'Linear Algebra & Electromagnetism',
      'Differential Equations & Organic Chemistry',
      'Quantum Physics & Physical Chemistry',
      'Numerical Analysis & Thermodynamics',
      'Applied Statistics & Solid State Physics',
    ],
  };

  var semId = 1;
  for (var courseId = 1; courseId <= 5; courseId++) {
    final focuses = semesterFocus[courseId]!;
    for (var semNum = 1; semNum <= 6; semNum++) {
      await db.insert('semesters', {
        'id': semId++,
        'course_id': courseId,
        'semester_number': semNum,
        'semester_name': 'Semester $semNum',
        'description': focuses[semNum - 1],
      });
    }
  }

  // 4. Subjects
  const subjects = [
    {
      'id': 1,
      'course_id': 1,
      'semester_id': 1,
      'subject_code': 'BCA101',
      'subject_name': 'Programming in C',
      'credits': 4,
      'description':
          'Structured programming, control loops, arrays, pointers, structures, unions, and file handling in C.',
    },
    {
      'id': 2,
      'course_id': 1,
      'semester_id': 2,
      'subject_code': 'BCA201',
      'subject_name': 'Data Structures & Algorithms',
      'credits': 4,
      'description':
          'Asymptotic complexity, linked lists, stacks, queues, trees, graphs, sorting and searching algorithms.',
    },
    {
      'id': 3,
      'course_id': 1,
      'semester_id': 3,
      'subject_code': 'BCA301',
      'subject_name': 'Database Management Systems',
      'credits': 4,
      'description':
          'ER modeling, relational algebra, SQL queries, normalization (1NF–BCNF), indexing, and ACID transactions.',
    },
    {
      'id': 4,
      'course_id': 2,
      'semester_id': 7,
      'subject_code': 'BCOM101',
      'subject_name': 'Financial Accounting I',
      'credits': 4,
      'description':
          'Double-entry bookkeeping, journal, ledger, trial balance, depreciation, and final accounts.',
    },
    {
      'id': 5,
      'course_id': 3,
      'semester_id': 13,
      'subject_code': 'BBA101',
      'subject_name': 'Principles of Management',
      'credits': 4,
      'description':
          'Management functions: planning, organizing, staffing, directing, controlling, Fayol and Taylor theories.',
    },
    {
      'id': 6,
      'course_id': 4,
      'semester_id': 19,
      'subject_code': 'BA101',
      'subject_name': 'English Literature & Composition',
      'credits': 4,
      'description':
          'Classical poetry, Elizabethan drama, modern prose analysis, rhetoric, and academic essay writing.',
    },
    {
      'id': 7,
      'course_id': 5,
      'semester_id': 25,
      'subject_code': 'BSC101',
      'subject_name': 'Differential & Integral Calculus',
      'credits': 4,
      'description':
          'Limits, continuity, Mean Value Theorems, partial differentiation, Taylor series, and multiple integrals.',
    },
  ];
  for (final sub in subjects) {
    await db.insert('subjects', sub);
  }

  // 5. Study Materials
  const materials = [
    {
      'id': 1,
      'course_id': 1,
      'semester_id': 1,
      'subject_id': 1,
      'title': 'C Programming Complete Unit 1-5 Notes',
      'description':
          'Full lecture notes covering C tokens, loops, functions, pointers, structures, and file I/O.',
      'material_type': 'Lecture Notes',
      'content_summary':
          'UNIT 1: Introduction to C & Flowcharts\nC is a structured, mid-level procedural programming language developed by Dennis Ritchie. Every C program begins execution from main().\n\nUNIT 2: Control Structures & Loops\nBranching uses if-else and switch-case. Iteration uses for, while, and do-while loops. do-while executes at least once before evaluating the condition.\n\nUNIT 3: Functions & Recursion\nCall by Value copies the argument value; Call by Reference passes the memory address using pointers (& and *).\n\nUNIT 4: Pointers & Dynamic Memory\nmalloc(), calloc(), realloc(), and free() declared in <stdlib.h> manage heap memory at runtime.\n\nUNIT 5: Structures, Unions & File Handling\nfopen(), fclose(), fprintf(), fscanf(), fread(), and fwrite() manipulate persistent files.',
      'file_size_bytes': 245760,
      'is_read': 0,
      'created_at': '2026-12-01T10:00:00',
    },
    {
      'id': 2,
      'course_id': 1,
      'semester_id': 2,
      'subject_id': 2,
      'title': 'Data Structures & Trees Quick Revision Guide',
      'description':
          'Stacks, queues, linked lists, binary search trees, AVL rotations, and Big-O complexity chart.',
      'material_type': 'Reference Guide',
      'content_summary':
          '1. Stacks (LIFO): Push and Pop operate in O(1) time. Applications: expression evaluation, undo history, function call stack.\n\n2. Queues (FIFO): Enqueue at rear, Dequeue at front. Circular queues avoid wasted array slots.\n\n3. Binary Search Tree (BST): Left subtree values < root < right subtree values. Inorder traversal produces sorted output.\n\n4. Sorting Complexities:\n- Merge Sort: O(n log n) worst & average\n- Quick Sort: O(n log n) average, O(n^2) worst\n- Binary Search: O(log n) on sorted arrays.',
      'file_size_bytes': 198400,
      'is_read': 0,
      'created_at': '2026-12-03T11:30:00',
    },
    {
      'id': 3,
      'course_id': 1,
      'semester_id': 3,
      'subject_id': 3,
      'title': 'DBMS Normalization & SQL Cheat Sheet',
      'description':
          'Step-by-step guide to 1NF, 2NF, 3NF, BCNF, ACID properties, and SQL join examples.',
      'material_type': 'Lecture Notes',
      'content_summary':
          'ACID PROPERTIES:\n- Atomicity: All operations succeed or all roll back.\n- Consistency: Database moves from one valid state to another.\n- Isolation: Concurrent transactions do not interfere.\n- Durability: Committed changes survive crashes.\n\nNORMAL FORMS:\n- 1NF: Atomic attributes, no repeating groups.\n- 2NF: In 1NF + no partial dependency on composite key.\n- 3NF: In 2NF + no transitive dependency (non-key -> non-key).\n- BCNF: For every X -> Y, X must be a superkey.\n\nSQL CLAUSES ORDER:\nSELECT -> FROM -> WHERE -> GROUP BY -> HAVING -> ORDER BY.',
      'file_size_bytes': 312000,
      'is_read': 0,
      'created_at': '2026-12-05T09:15:00',
    },
    {
      'id': 4,
      'course_id': 2,
      'semester_id': 7,
      'subject_id': 4,
      'title': 'Financial Accounting Final Accounts Workbook',
      'description':
          'Golden rules of accounting, trial balance reconciliation, Trading & P&L, and Balance Sheet.',
      'material_type': 'Lab Manual',
      'content_summary':
          'GOLDEN RULES OF ACCOUNTING:\n1. Personal Account: Debit the receiver, Credit the giver.\n2. Real Account: Debit what comes in, Credit what goes out.\n3. Nominal Account: Debit all expenses and losses, Credit all incomes and gains.\n\nFINAL ACCOUNTS:\n- Trading Account determines Gross Profit / Gross Loss.\n- Profit & Loss Account determines Net Profit / Net Loss.\n- Balance Sheet presents Assets = Liabilities + Capital.',
      'file_size_bytes': 184320,
      'is_read': 0,
      'created_at': '2026-12-06T14:00:00',
    },
    {
      'id': 5,
      'course_id': 3,
      'semester_id': 13,
      'subject_id': 5,
      'title': 'Principles of Management Case Study Pack',
      'description':
          'Henri Fayol 14 principles, F.W. Taylor scientific management, and leadership styles.',
      'material_type': 'E-Book',
      'content_summary':
          'FAYOL vs TAYLOR:\n- F.W. Taylor (Scientific Management): Focused on shop-floor efficiency, time & motion study, and piece-rate wages.\n- Henri Fayol (Administrative Theory): Formulated 14 principles including Division of Work, Unity of Command, Scalar Chain, and Esprit de Corps.\n\nPOSDCORB FUNCTIONS:\nPlanning, Organizing, Staffing, Directing, Coordinating, Reporting, Budgeting.',
      'file_size_bytes': 224500,
      'is_read': 0,
      'created_at': '2026-12-07T16:20:00',
    },
    {
      'id': 6,
      'course_id': 4,
      'semester_id': 19,
      'subject_id': 6,
      'title': 'English Literature Poetic Devices Handbook',
      'description':
          'Metaphor, simile, personification, sonnet structures, and critical appreciation tips.',
      'material_type': 'Reference Guide',
      'content_summary':
          'KEY LITERARY DEVICES:\n- Metaphor: Direct implicit comparison without like/as.\n- Simile: Explicit comparison using like or as.\n- Alliteration: Repetition of initial consonant sounds.\n- Shakespearean Sonnet: 14 lines in iambic pentameter (ABAB CDCD EFEF GG).',
      'file_size_bytes': 152000,
      'is_read': 0,
      'created_at': '2026-12-08T12:10:00',
    },
    {
      'id': 7,
      'course_id': 5,
      'semester_id': 25,
      'subject_id': 7,
      'title': 'Calculus Theorems & Formula Compendium',
      'description':
          'Rolle Theorem, Lagrange Mean Value Theorem, Maclaurin series, and standard integrals.',
      'material_type': 'Syllabus',
      'content_summary':
          'MEAN VALUE THEOREMS:\n1. Rolle Theorem: If f is continuous on [a,b], differentiable on (a,b), and f(a)=f(b), then f\'(c)=0 for some c in (a,b).\n2. Lagrange MVT: f\'(c) = [f(b) - f(a)] / (b - a).\n3. Leibnitz Theorem gives the nth derivative of a product of two functions.',
      'file_size_bytes': 209920,
      'is_read': 0,
      'created_at': '2026-12-09T08:45:00',
    },
  ];
  for (final m in materials) {
    await db.insert('study_materials', m);
  }

  // 6. Previous Year Question Papers
  const papers = [
    {
      'id': 1,
      'course_id': 1,
      'semester_id': 1,
      'subject_id': 1,
      'title': 'Programming in C - University Paper May/June 2025',
      'exam_year': 2025,
      'exam_session': 'May/June',
      'university_name': 'Bangalore Central University',
      'sample_questions':
          'PART A (2 Marks Each):\n1. Define pointer variable in C.\n2. Differentiate while and do-while loops.\n3. What is the purpose of sizeof() operator?\n\nPART B (5 Marks Each):\n4. Explain recursion with a factorial C program.\n5. Write a C program to check if a string is a palindrome.\n\nPART C (10 Marks Each):\n6. Explain call by value vs call by reference with swap example.\n7. Describe dynamic memory allocation functions (malloc, calloc, realloc, free).',
      'answer_key_summary':
          'Q1: A pointer stores the memory address of another variable.\nQ2: while is entry-controlled (0+ runs); do-while is exit-controlled (1+ runs).\nQ3: sizeof() returns storage size in bytes at compile time.\nQ6: Call by value passes copies; call by reference passes addresses via * and &.',
      'file_size_bytes': 164000,
    },
    {
      'id': 2,
      'course_id': 1,
      'semester_id': 3,
      'subject_id': 3,
      'title': 'DBMS End Semester Paper Nov/Dec 2024',
      'exam_year': 2024,
      'exam_session': 'Nov/Dec',
      'university_name': 'Bangalore Central University',
      'sample_questions':
          'PART A (2 Marks Each):\n1. Define Primary Key and Foreign Key.\n2. What is Data Independence?\n\nPART B (5 Marks Each):\n3. Explain ACID properties of a transaction.\n4. Differentiate WHERE and HAVING clauses in SQL.\n\nPART C (10 Marks Each):\n5. Normalize an unnormalized student-course table up to BCNF with examples.',
      'answer_key_summary':
          'Q1: Primary Key uniquely identifies rows (NOT NULL + UNIQUE); Foreign Key links to a primary key in another table.\nQ3: Atomicity, Consistency, Isolation, Durability.\nQ4: WHERE filters individual rows before GROUP BY; HAVING filters aggregated groups.',
      'file_size_bytes': 172500,
    },
    {
      'id': 3,
      'course_id': 2,
      'semester_id': 7,
      'subject_id': 4,
      'title': 'Financial Accounting I Question Paper May/June 2025',
      'exam_year': 2025,
      'exam_session': 'May/June',
      'university_name': 'Mumbai University',
      'sample_questions':
          '1. State the three Golden Rules of Accounting. (5M)\n2. Explain Straight Line vs Written Down Value depreciation. (5M)\n3. Prepare Trading, Profit & Loss Account and Balance Sheet from Trial Balance. (15M)',
      'answer_key_summary':
          'Q1: Personal (Debit receiver/Credit giver), Real (Debit comes in/Credit goes out), Nominal (Debit expenses/Credit incomes).\nQ2: SLM charges fixed depreciation on original cost; WDV charges fixed % on diminishing balance.',
      'file_size_bytes': 158000,
    },
    {
      'id': 4,
      'course_id': 5,
      'semester_id': 25,
      'subject_id': 7,
      'title': 'Differential & Integral Calculus Paper April/May 2025',
      'exam_year': 2025,
      'exam_session': 'April/May',
      'university_name': 'Pune University',
      'sample_questions':
          '1. State Rolle\'s Theorem and verify it for f(x) = x^2 - 4 on [-2, 2]. (5M)\n2. State and prove Euler\'s Theorem on homogeneous functions. (10M)',
      'answer_key_summary':
          'Q1: f(-2)=0=f(2), f\'(x)=2x=0 at x=0 in (-2,2), hence verified.\nQ2: If u(x,y) is homogeneous of degree n, then x*(du/dx) + y*(du/dy) = n*u.',
      'file_size_bytes': 149000,
    },
  ];
  for (final qp in papers) {
    await db.insert('question_papers', qp);
  }

  // 7. Important Questions & Answers
  const qas = [
    {
      'id': 1,
      'course_id': 1,
      'semester_id': 1,
      'subject_id': 1,
      'unit_name': 'Unit 3: Pointers',
      'question': 'Explain Call by Value vs Call by Reference in C with a swap example.',
      'answer':
          'In Call by Value, copies of actual arguments are passed to formal parameters, so changes inside the function do not alter the caller variables.\n\nIn Call by Reference, addresses (&a, &b) are passed to pointer parameters (int *x, int *y). Dereferencing (*x) directly modifies the original memory locations.',
      'marks_weightage': 10,
      'difficulty': 'Medium',
      'is_frequently_asked': 1,
    },
    {
      'id': 2,
      'course_id': 1,
      'semester_id': 3,
      'subject_id': 3,
      'unit_name': 'Unit 2: Normalization',
      'question': 'What is Boyce-Codd Normal Form (BCNF)? How does it differ from 3NF?',
      'answer':
          'A relation is in BCNF if for every non-trivial functional dependency X -> Y, X is a superkey. Unlike 3NF (which permits Y to be a prime attribute even when X is not a superkey), BCNF removes all redundancy caused by functional dependencies.',
      'marks_weightage': 10,
      'difficulty': 'Hard',
      'is_frequently_asked': 1,
    },
    {
      'id': 3,
      'course_id': 2,
      'semester_id': 7,
      'subject_id': 4,
      'unit_name': 'Unit 1: Accounting Basics',
      'question': 'State the Golden Rules of Accounting with one example each.',
      'answer':
          '1. Personal Account: Debit the receiver, Credit the giver (e.g., Cash paid to Rahul).\n2. Real Account: Debit what comes in, Credit what goes out (e.g., Furniture purchased for cash).\n3. Nominal Account: Debit all expenses and losses, Credit all incomes and gains (e.g., Rent paid).',
      'marks_weightage': 5,
      'difficulty': 'Easy',
      'is_frequently_asked': 1,
    },
    {
      'id': 4,
      'course_id': 3,
      'semester_id': 13,
      'subject_id': 5,
      'unit_name': 'Unit 1: Management Theories',
      'question': 'Compare Henri Fayol\'s Administrative Theory and F.W. Taylor\'s Scientific Management.',
      'answer':
          'Taylor adopted a bottom-up shop-floor perspective focused on worker productivity, standardization, and time-motion study. Fayol adopted a top-down managerial perspective defining 14 universal management principles applicable across entire organizations.',
      'marks_weightage': 10,
      'difficulty': 'Medium',
      'is_frequently_asked': 1,
    },
    {
      'id': 5,
      'course_id': 5,
      'semester_id': 25,
      'subject_id': 7,
      'unit_name': 'Unit 2: Differentiation',
      'question': 'Explain the geometrical meaning of Rolle\'s Theorem.',
      'answer':
          'If a continuous smooth curve y = f(x) has equal heights at endpoints f(a) = f(b), there exists at least one point c in (a,b) where the tangent to the curve is horizontal (f\'(c) = 0), i.e., parallel to the x-axis.',
      'marks_weightage': 5,
      'difficulty': 'Medium',
      'is_frequently_asked': 1,
    },
  ];
  for (final qa in qas) {
    await db.insert('important_qa', qa);
  }

  // 8. Quizzes
  const quizzes = [
    {
      'id': 1,
      'course_id': 1,
      'semester_id': 1,
      'subject_id': 1,
      'title': 'C Programming Fundamentals Mastery Quiz',
      'description': 'Test pointers, storage classes, dynamic memory, and loops in C.',
      'duration_minutes': 10,
      'total_marks': 5,
      'passing_marks': 3,
      'difficulty': 'Medium',
    },
    {
      'id': 2,
      'course_id': 1,
      'semester_id': 3,
      'subject_id': 3,
      'title': 'DBMS & SQL Core Concepts Quiz',
      'description': 'Practice ACID transactions, SQL clauses, keys, and normal forms.',
      'duration_minutes': 10,
      'total_marks': 4,
      'passing_marks': 2,
      'difficulty': 'Medium',
    },
    {
      'id': 3,
      'course_id': 2,
      'semester_id': 7,
      'subject_id': 4,
      'title': 'Financial Accounting Basics Quiz',
      'description': 'Check golden rules, trial balance, and asset classification.',
      'duration_minutes': 8,
      'total_marks': 3,
      'passing_marks': 2,
      'difficulty': 'Easy',
    },
  ];
  for (final q in quizzes) {
    await db.insert('quizzes', q);
  }

  // 9. Quiz Questions
  const quizQuestions = [
    {
      'id': 1,
      'quiz_id': 1,
      'question_text': 'Which operator accesses the value at the address stored in a pointer variable in C?',
      'option_a': '& (Address-of)',
      'option_b': '* (Dereference)',
      'option_c': '-> (Arrow)',
      'option_d': '% (Modulo)',
      'correct_option': 'B',
      'explanation': 'The unary * operator dereferences a pointer to read or modify the value at its stored address.',
      'marks': 1,
      'question_order': 1,
    },
    {
      'id': 2,
      'quiz_id': 1,
      'question_text': 'What is the default storage class for local variables inside a C function?',
      'option_a': 'static',
      'option_b': 'extern',
      'option_c': 'auto',
      'option_d': 'register',
      'correct_option': 'C',
      'explanation': 'Local variables automatically receive the auto storage class unless specified otherwise.',
      'marks': 1,
      'question_order': 2,
    },
    {
      'id': 3,
      'quiz_id': 1,
      'question_text': 'Which header declares malloc() and free()?',
      'option_a': '<stdio.h>',
      'option_b': '<stdlib.h>',
      'option_c': '<string.h>',
      'option_d': '<math.h>',
      'correct_option': 'B',
      'explanation': 'Dynamic memory allocation functions live in <stdlib.h>.',
      'marks': 1,
      'question_order': 3,
    },
    {
      'id': 4,
      'quiz_id': 1,
      'question_text': 'An array identifier without brackets represents:',
      'option_a': 'The last element',
      'option_b': 'Array length',
      'option_c': 'Base address of the first element',
      'option_d': 'Sum of elements',
      'correct_option': 'C',
      'explanation': 'In expressions, an array name decays to a pointer to its first element.',
      'marks': 1,
      'question_order': 4,
    },
    {
      'id': 5,
      'quiz_id': 1,
      'question_text': 'Which loop executes its body at least once?',
      'option_a': 'for',
      'option_b': 'while',
      'option_c': 'do-while',
      'option_d': 'switch',
      'correct_option': 'C',
      'explanation': 'do-while evaluates the loop condition after running the body once.',
      'marks': 1,
      'question_order': 5,
    },
    {
      'id': 6,
      'quiz_id': 2,
      'question_text': 'Which ACID property guarantees all-or-nothing transaction execution?',
      'option_a': 'Consistency',
      'option_b': 'Isolation',
      'option_c': 'Atomicity',
      'option_d': 'Durability',
      'correct_option': 'C',
      'explanation': 'Atomicity ensures either every operation in a transaction commits or all are rolled back.',
      'marks': 1,
      'question_order': 1,
    },
    {
      'id': 7,
      'quiz_id': 2,
      'question_text': 'Which SQL clause filters groups created by GROUP BY?',
      'option_a': 'WHERE',
      'option_b': 'HAVING',
      'option_c': 'ORDER BY',
      'option_d': 'DISTINCT',
      'correct_option': 'B',
      'explanation': 'HAVING filters aggregated groups after GROUP BY; WHERE filters individual rows prior to grouping.',
      'marks': 1,
      'question_order': 2,
    },
    {
      'id': 8,
      'quiz_id': 2,
      'question_text': '2NF eliminates which type of dependency?',
      'option_a': 'Transitive dependency',
      'option_b': 'Partial dependency',
      'option_c': 'Multivalued dependency',
      'option_d': 'Join dependency',
      'correct_option': 'B',
      'explanation': 'A relation in 2NF has no partial functional dependency of non-prime attributes on a composite key.',
      'marks': 1,
      'question_order': 3,
    },
    {
      'id': 9,
      'quiz_id': 2,
      'question_text': 'Which key uniquely identifies rows and cannot contain NULL?',
      'option_a': 'Foreign Key',
      'option_b': 'Primary Key',
      'option_c': 'Alternate Key',
      'option_d': 'Candidate Key',
      'correct_option': 'B',
      'explanation': 'A Primary Key enforces both UNIQUE and NOT NULL constraints.',
      'marks': 1,
      'question_order': 4,
    },
    {
      'id': 10,
      'quiz_id': 3,
      'question_text': '"Debit what comes in, Credit what goes out" applies to:',
      'option_a': 'Personal Account',
      'option_b': 'Real Account',
      'option_c': 'Nominal Account',
      'option_d': 'Capital Account',
      'correct_option': 'B',
      'explanation': 'Real accounts track tangible and intangible assets.',
      'marks': 1,
      'question_order': 1,
    },
    {
      'id': 11,
      'quiz_id': 3,
      'question_text': 'A Trial Balance is prepared to verify:',
      'option_a': 'Net Profit',
      'option_b': 'Arithmetical accuracy of ledger postings',
      'option_c': 'Bank balance',
      'option_d': 'Inventory value',
      'correct_option': 'B',
      'explanation': 'Trial balance checks that total debits equal total credits across ledger accounts.',
      'marks': 1,
      'question_order': 2,
    },
    {
      'id': 12,
      'quiz_id': 3,
      'question_text': 'Goodwill is classified as:',
      'option_a': 'Current Asset',
      'option_b': 'Intangible Fixed Asset',
      'option_c': 'Fictitious Asset',
      'option_d': 'Liability',
      'correct_option': 'B',
      'explanation': 'Goodwill lacks physical substance but delivers long-term economic value.',
      'marks': 1,
      'question_order': 3,
    },
  ];
  for (final qq in quizQuestions) {
    await db.insert('quiz_questions', qq);
  }

  // 10. Sample Personal Notes
  await db.insert('personal_notes', {
    'title': 'C Pointers Revision Checklist',
    'content':
        '1. Always initialize pointers before dereferencing.\n2. Pair every malloc() with free().\n3. Practice swap() using call by reference.',
    'tags': 'C, Pointers, BCA101',
    'category': 'Programming',
    'color_hex': '#CCFBF1',
    'is_pinned': 1,
    'created_at': '2026-12-10T09:00:00',
    'updated_at': '2026-12-10T09:00:00',
  });
  await db.insert('personal_notes', {
    'title': 'DBMS BCNF Exam Formula',
    'content':
        'Check left-hand side of every non-trivial FD: if LHS is NOT a superkey, decompose the table!',
    'tags': 'DBMS, Normalization, Exam',
    'category': 'Database',
    'color_hex': '#E0F2FE',
    'is_pinned': 0,
    'created_at': '2026-12-12T15:30:00',
    'updated_at': '2026-12-12T15:30:00',
  });

  // 11. Sample Bookmarks & Notifications
  await db.insert('bookmarks', {
    'item_type': 'material',
    'item_id': 1,
    'title': 'C Programming Complete Unit 1-5 Notes',
    'subtitle': 'BCA • Semester 1 • Lecture Notes',
    'created_at': '2026-12-14T10:00:00',
  });

  await db.insert('notifications', {
    'title': 'Offline Study Pack Ready',
    'message':
        'All BCA, B.Com, BBA, BA, and B.Sc starter materials, previous year papers, and MCQ quizzes are preloaded for offline study.',
    'notification_type': 'General',
    'is_read': 0,
    'created_at': '2026-12-15T08:00:00',
  });
  await db.insert('notifications', {
    'title': 'Practice DBMS Quiz Before Internals',
    'message':
        'Test your readiness on ACID properties, SQL HAVING clauses, and normalization with the 4-question DBMS quiz.',
    'notification_type': 'Quiz',
    'is_read': 0,
    'created_at': '2026-12-16T09:30:00',
  });
}

