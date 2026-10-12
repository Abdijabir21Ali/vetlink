# VetLink — Integrated Livestock Market and VetCare Mobile Application

**Connecting pastoralists, veterinary professionals, and livestock buyers through one mobile platform.**

VetLink is a mobile application designed to improve access to veterinary services and make livestock trading more accessible for pastoralist communities in Kenya. The application integrates animal healthcare and livestock market functionalities into a single platform, allowing users to manage animal health, request veterinary assistance, list livestock for sale, and connect with potential buyers.

The project addresses two key challenges: limited access to qualified veterinary professionals and inefficiencies in traditional livestock market systems.

---

## Table of Contents

- [About the Project](#about-the-project)
- [Problem Statement](#problem-statement)
- [Objectives](#objectives)
- [Key Features](#key-features)
- [User Roles](#user-roles)
- [Application Workflow](#application-workflow)
- [Technology Stack](#technology-stack)
- [System Architecture](#system-architecture)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Security and Limitations](#security-and-limitations)
- [Future Improvements](#future-improvements)
- [Project Status](#project-status)
- [Author](#author)
- [License](#license)

---

## About the Project

VetLink brings veterinary care and livestock trading together in one mobile application. Instead of relying entirely on separate, traditional processes, pastoralists can use the platform to manage livestock information, maintain animal health records, seek veterinary assistance, and advertise animals for sale.

Buyers can browse livestock listings and contact sellers directly, while veterinary officers can manage service requests and maintain animal health records. Administrators support platform management and user verification.

VetLink is being developed with the needs of Kenyan pastoralist communities in mind, particularly those who face challenges accessing animal healthcare and efficient livestock markets.

## Problem Statement

Livestock farming is an important source of livelihood for many pastoralist households in Kenya. However, several challenges affect livestock productivity and market participation:

- **Limited veterinary access:** Pastoralists may struggle to locate and reach qualified veterinary professionals when animals require treatment.
- **Poor animal health record management:** Treatment and vaccination information may be difficult to maintain and retrieve consistently.
- **Inefficient livestock trading:** Traditional market structures can limit access to buyers and reliable market opportunities.
- **Limited market visibility:** Sellers may struggle to advertise their animals to a wider range of potential buyers.

VetLink aims to address these challenges through an integrated, mobile-based solution.

## Objectives

### General Objective

To develop an integrated mobile application that improves access to veterinary services and facilitates livestock trading among pastoralist communities in Kenya.

### Specific Objectives

1. To enable pastoralists to access veterinary services and manage livestock health information.
2. To facilitate livestock listing, browsing, and direct communication between buyers and sellers.
3. To integrate veterinary care and livestock market functionalities into one platform to address gaps in veterinary access and traditional livestock trading systems.

## Key Features

### 1. Veterinary Care

- Browse available veterinary professionals.
- Submit veterinary service requests.
- Request urgent veterinary assistance through an emergency alert feature.
- Manage veterinary appointments and request statuses.
- Maintain animal health records, including treatment and vaccination information.
- Receive relevant service updates and notifications.

### 2. Livestock Marketplace

- Create livestock listings with relevant animal details.
- Include information such as species, breed, age, price, and health status.
- Browse available livestock for sale.
- Search and filter listings according to relevant criteria.
- Save interesting listings, where supported.
- Contact sellers directly by phone.

### 3. User Authentication and Dashboards

- Register and sign in to the application.
- Provide role-specific access to application features.
- Display dashboards tailored to each user type.
- Manage relevant user profile information.

### 4. Administration

- Manage platform users.
- Verify veterinary professionals.
- Monitor listings and reported issues.
- Support appropriate platform oversight.

*The final availability of individual features depends on the implemented version of the application.*

## User Roles

VetLink has four main user roles:

| User | Main Responsibilities |
|---|---|
| **Pastoralist** | Manage livestock information, request veterinary services, view animal health records, create livestock listings, and contact veterinary professionals. |
| **Veterinary Officer** | Review service requests, accept or reject appointments, provide veterinary services, and maintain animal health records. |
| **Buyer** | Browse livestock listings, search for suitable animals, review listing details, and contact sellers directly. |
| **Administrator** | Manage users, verify veterinary professionals, oversee listings, and support platform administration. |

Each role is intended to have its own dashboard and permissions appropriate to its responsibilities.

## Application Workflow

The application follows this general workflow:

1. **Access:** A user registers or signs in.
2. **Role identification:** The application identifies the user's role and displays the relevant dashboard.
3. **Service selection:** The user accesses veterinary care, livestock marketplace, or administrative functions according to their permissions.
4. **Request or transaction initiation:** Pastoralists request veterinary assistance or list livestock; buyers browse listings and contact sellers.
5. **Processing:** Veterinary officers respond to service requests, while sellers and buyers communicate directly.
6. **Record management:** Relevant livestock, health, appointment, and listing information is stored and updated.
7. **Feedback and updates:** Users receive relevant status updates or notifications where implemented.

## Technology Stack

The planned development technologies include:

| Technology | Purpose |
|---|---|
| **Flutter** | Mobile application user interface and cross-platform development. |
| **Dart** | Primary programming language for Flutter development. |
| **Firebase Authentication** | User registration and authentication. |
| **Cloud Firestore** | Storage and retrieval of application data. |
| **Firebase Cloud Messaging** | Push notifications, where configured. |
| **Android Studio** | Development, testing, and debugging environment. |
| **Git and GitHub** | Version control and source code management. |

The final technology stack should reflect the tools and services actually configured in the repository.

## System Architecture

VetLink follows a mobile-client and cloud-backend approach.

```text
          VETLINK MOBILE APPLICATION
                       |
          +------------+------------+
          |            |            |
     Pastoralist   Vet Officer    Buyer
          |            |            |
          +------------+------------+
                       |
              Application Services
                       |
          +------------+------------+
          |                         |
 Firebase Authentication      Cloud Firestore
          |                         |
       Sign-in              Application Data
                       |
              Notifications
           (where configured)
```

The administrator accesses authorized management functions through the application's administrative interface.

## Getting Started

### Prerequisites

Before running the project, ensure you have:

- Android Studio installed.
- Flutter SDK installed and configured.
- Dart SDK available through Flutter.
- Git installed.
- An Android emulator or compatible Android device.
- Firebase project configuration if the application uses Firebase services.

### Installation

**1. Clone the repository**

```bash
git clone https://github.com/Abdijabir21Ali/vetlink.git
```

**2. Navigate to the project directory**

```bash
cd vetlink
```

**3. Install project dependencies**

```bash
flutter pub get
```

**4. Configure Firebase**

If Firebase is used, configure the application with your own Firebase project and the appropriate Android configuration files. Enable only the Firebase services required by your implementation.

**5. Check the Flutter environment**

```bash
flutter doctor
```

**6. Run the application**

Connect an Android device or start an emulator, then execute:

```bash
flutter run
```

These instructions assume the repository contains a valid Flutter project with a `pubspec.yaml` file. Additional configuration may be required depending on the current implementation.

## Project Structure

A typical Flutter structure for VetLink may look like this:

```text
vetlink/
├── android/
├── assets/
├── lib/
│   ├── main.dart
│   ├── models/
│   ├── screens/
│   ├── widgets/
│   ├── services/
│   ├── repositories/
│   └── utils/
├── test/
├── pubspec.yaml
├── .gitignore
└── README.md
```

- `models/` — Application data models.
- `screens/` — Application screens and role-specific dashboards.
- `widgets/` — Reusable user interface components.
- `services/` — Authentication, database, notification, and other service integrations.
- `repositories/` — Data access logic, if this layer is used.
- `utils/` — Shared helper functions and constants.
- `test/` — Automated tests.

This is a suggested organization; adapt it to match the actual folders in the repository.

## Security and Limitations

VetLink is intended to support veterinary service access and livestock market participation, but it does not replace professional veterinary diagnosis or treatment.

Important considerations include:

- Veterinary professionals should be appropriately verified.
- User access should be controlled according to assigned roles.
- Sensitive data should be protected through suitable authentication and database security rules.
- Emergency alerts depend on veterinary availability, connectivity, and timely responses; the feature cannot guarantee immediate assistance.
- Livestock information and health claims should be verified appropriately.
- Connectivity limitations in remote areas may affect access to online services.

The project is not intended to provide AI-based disease diagnosis, predictive analytics, or fully automated mobile-money payments unless these capabilities are developed separately.

## Future Improvements

Potential future enhancements include:

- SMS or USSD access for users with limited internet connectivity.
- Improved offline data capture and synchronization.
- Integration with mobile-money payment services.
- Location-based discovery of veterinary professionals and livestock markets.
- Enhanced livestock health monitoring and reporting.
- Additional market information and price transparency tools.
- Expanded testing, accessibility improvements, and performance optimization.

These are proposed enhancements rather than claims about existing functionality.

## Project Status

VetLink is an academic software development project focused on integrating livestock healthcare and marketplace services into one mobile application.

Development, testing, and feature availability may vary as the project progresses. The repository should be consulted for the current implementation.

## Author

**Abdijabir Ali Issack**

Computer Science Project  
Kenya

## License

No open-source license has been specified yet. Unless a license is added to the repository, the project should not be assumed to be available for unrestricted reuse or redistribution.

