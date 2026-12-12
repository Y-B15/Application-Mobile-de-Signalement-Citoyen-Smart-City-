# 🏙️ CityAlert — Cahier des charges

> Application mobile de signalement citoyen pour une ville intelligente (\*Smart City\*).
> Projet de fin de semestre — \*\*EST Sidi Bennour (ESTSB)\*\*

|||
|-|-|
|**Projet**|CityAlert (Smart City)|
|**Réalisé par**|EL BOUANANI Yahya|
|**Filière**|Génie Informatique|
|**Encadrant**|Prof Samaa|
|**Année universitaire**|2026 / 2027|
|**Technologies**|Flutter · Firebase (Auth, Firestore, App Check) · Google Maps · Cloudinary|
|**Plateforme cible**|Android|

\---

## Sommaire

1. [Présentation du projet](#1-présentation-du-projet)
2. [Objectifs](#2-objectifs)
3. [Périmètre et acteurs](#3-périmètre-et-acteurs)
4. [Besoins fonctionnels](#4-besoins-fonctionnels)
5. [Besoins non fonctionnels](#5-besoins-non-fonctionnels)
6. [Contraintes](#6-contraintes)
7. [Architecture technique](#7-architecture-technique)
8. [Modèle de données](#8-modèle-de-données)
9. [Sécurité](#9-sécurité)
10. [Interface et design](#10-interface-et-design)
11. [Installation et configuration](#11-installation-et-configuration)
12. [Cahier de recette (tests)](#12-cahier-de-recette-tests)
13. [Déroulement du projet](#13-déroulement-du-projet)
14. [Limites et perspectives](#14-limites-et-perspectives)
15. [Livrables](#15-livrables)

\---

## 1\. Présentation du projet

### 1.1 Contexte

Dans une ville, les problèmes du quotidien (nids-de-poule, lampadaires en panne, dépôts sauvages) sont souvent signalés tardivement, par des canaux dispersés, sans suivi pour le citoyen. Les services municipaux, de leur côté, manquent d'une vue centralisée pour prioriser et suivre les interventions.

### 1.2 Problématique

Comment permettre à un citoyen de signaler rapidement un problème urbain, de suivre son traitement, et aux services de la ville de le prendre en charge de façon organisée ?

### 1.3 Solution proposée

**CityAlert** est une application mobile qui met en relation les citoyens et les services de la ville :

* le **citoyen** signale un problème (photo, position GPS, description) et suit son avancement ;
* l'**agent municipal** reçoit les signalements, assigne une équipe, marque le problème comme résolu, et le citoyen est prévenu automatiquement.

\---

## 2\. Objectifs

|#|Objectif|
|-|-|
|O1|Permettre de signaler un problème en moins d'une minute (catégorie, photo, position automatique).|
|O2|Donner de la visibilité : carte de tous les signalements et suivi de leur statut.|
|O3|Favoriser l'engagement citoyen (soutiens, commentaires, points, badges).|
|O4|Offrir aux agents un espace de traitement : liste, assignation d'équipe, résolution.|
|O5|Garantir la sécurité des comptes et des données (rôles, règles de sécurité, vérifications anti-robot).|
|O6|Fournir des statistiques claires sur la résolution des problèmes.|

\---

## 3\. Périmètre et acteurs

### 3.1 Acteurs

|Acteur|Description|Accès|
|-|-|-|
|**Visiteur**|Personne non connectée.|Introduction, inscription, connexion.|
|**Citoyen**|Utilisateur inscrit et vérifié par e-mail.|Carte, signalements, suivi, commentaires, profil.|
|**Agent / Administrateur**|Employé de la ville (rôle `agent` ou `admin`).|Espace agent protégé : tableau de bord, assignation, résolution, équipes.|

### 3.2 Cycle de vie d'un signalement

```mermaid
flowchart LR
    A\[Signalé] -->|Assignation équipe| B\[En cours]
    B -->|Marqué résolu| C\[Résolu]
```

Le citoyen reçoit une notification à chaque changement d'état.

### 3.3 Hors périmètre (version actuelle)

iOS, application web publique, notifications push lorsque l'application est fermée, paiement, intégration aux systèmes internes de la mairie.

\---

## 4\. Besoins fonctionnels

### 4.1 Authentification et compte

|Réf.|Fonctionnalité|Priorité|
|-|-|-|
|F1.1|Inscription par e-mail et mot de passe, avec vérification de l'adresse e-mail.|Haute|
|F1.2|Connexion par e-mail / mot de passe.|Haute|
|F1.3|Connexion avec Google.|Moyenne|
|F1.4|Réinitialisation du mot de passe par e-mail.|Haute|
|F1.5|Vérification « je ne suis pas un robot » (grille d'icônes) à l'inscription, à la réinitialisation, et après 3 échecs de connexion.|Moyenne|
|F1.6|Modification du profil (nom, téléphone, e-mail avec confirmation) et déconnexion.|Moyenne|
|F1.7|Suppression du compte.|Basse|

### 4.2 Signalements (citoyen)

|Réf.|Fonctionnalité|Priorité|
|-|-|-|
|F2.1|Créer un signalement : catégorie, description, photo (appareil photo ou galerie), position GPS et adresse automatiques.|Haute|
|F2.2|Signalement **urgent** pour un danger immédiat (type de danger, description, photo). Traité en priorité par les agents.|Haute|
|F2.3|Carte interactive (Google Maps) avec marqueurs par catégorie et filtres.|Haute|
|F2.4|« Mon espace » : liste de mes signalements, compteurs par statut, filtres (Tous / En cours / Résolu).|Haute|
|F2.5|Détail d'un signalement : statut, chronologie, photo plein écran (zoom), adresse.|Haute|
|F2.6|Modifier la description ou supprimer un signalement tant qu'il n'est pas résolu.|Moyenne|
|F2.7|Signaler un contenu abusif.|Basse|
|F2.8|Évaluer la résolution (1 à 5 étoiles et commentaire).|Basse|
|F2.9|File d'attente hors ligne : un signalement créé sans connexion est envoyé au retour du réseau.|Moyenne|

### 4.3 Communauté et engagement

|Réf.|Fonctionnalité|Priorité|
|-|-|-|
|F3.1|**Soutenir** un signalement (un soutien par utilisateur, annulable).|Moyenne|
|F3.2|Commenter un signalement et aimer les commentaires.|Moyenne|
|F3.3|Notifications dans l'application, **en temps réel** (bannière et compteur de non lues) : nouveau commentaire, prise en charge, résolution.|Haute|
|F3.4|Points, niveaux et badges calculés à partir de l'activité (10 points par signalement, +40 s'il est résolu).|Basse|
|F3.5|Statistiques de la ville : taux de résolution, répartition par catégorie, tendance (semaine / mois / année).|Moyenne|

### 4.4 Espace agent (accès restreint)

|Réf.|Fonctionnalité|Priorité|
|-|-|-|
|F4.1|Accès réservé aux comptes ayant le rôle `agent` ou `admin`, avec **ressaisie du mot de passe** (valable 15 minutes, comptes e-mail).|Haute|
|F4.2|Tableau de bord adapté au téléphone : indicateurs (signalements du jour, délai moyen, taux de résolution) et signalements prioritaires. Version complète pour grand écran.|Haute|
|F4.3|Liste de tous les signalements avec recherche et filtres.|Haute|
|F4.4|Assigner une équipe (par service : Voirie, Éclairage public, Propreté, Urgence).|Haute|
|F4.5|Marquer un signalement comme résolu, avec confirmation. Le citoyen est notifié.|Haute|
|F4.6|Consultation des équipes : disponibilité et interventions en cours.|Moyenne|

### 4.5 Paramètres

Thème clair / sombre, activation des notifications, rayon de proximité, langue française.

\---

## 5\. Besoins non fonctionnels

|Domaine|Exigence|
|-|-|
|**Ergonomie**|Interface fidèle à la maquette Figma, thèmes clair et sombre, navigation simple (carte / mon espace).|
|**Performance**|Compression des photos avant envoi (1280 px), chargement progressif, actualisation ciblée des écrans.|
|**Temps réel**|Les signalements et notifications se mettent à jour sans relancer l'application.|
|**Fiabilité**|Gestion des erreurs réseau, messages clairs, file d'attente hors ligne.|
|**Sécurité**|Rôles, règles Firestore, ré-authentification des agents, App Check, secrets hors du dépôt Git.|
|**Maintenabilité**|Architecture en couches (modèles, dépôts de données, écrans) avec interfaces et implémentations interchangeables.|
|**Portabilité**|Android (Flutter permet une extension vers iOS).|
|**Coût**|Projet réalisable avec les offres gratuites des services utilisés.|

\---

## 6\. Contraintes

* Délai : projet de fin de semestre.
* Maquette de référence : prototype Figma à reproduire fidèlement.
* Budget nul : forfait gratuit de Firebase (Spark), de Cloudinary et quota gratuit de Google Maps.
* Pas de Cloud Functions : les notifications ne sont donc pas des *push* système lorsque l'application est fermée.
* Les photos sont stockées sur Cloudinary (le stockage Firebase demande une offre payante).

\---

## 7\. Architecture technique

### 7.1 Vue d'ensemble

```mermaid
flowchart TB
    subgraph App\["Application Flutter"]
        UI\["Écrans (features)"]
        SVC\["Services (locator)"]
        REPO\["Dépôts de données (interfaces)"]
        UI --> SVC --> REPO
    end
    REPO --> AUTH\["Firebase Authentication"]
    REPO --> DB\["Cloud Firestore"]
    REPO --> IMG\["Cloudinary (photos)"]
    UI --> MAPS\["Google Maps SDK"]
    APP\["Firebase App Check"] -.protège.-> DB
```

### 7.2 Technologies

|Couche|Technologie|Rôle|
|-|-|-|
|Application|**Flutter / Dart 3** (Material 3)|Interface mobile|
|Authentification|**Firebase Auth** + Google Sign-In|Comptes, e-mail, Google|
|Base de données|**Cloud Firestore**|Données en temps réel|
|Sécurité serveur|**Règles Firestore** + **App Check**|Contrôle d'accès|
|Photos|**Cloudinary** (envoi non signé)|Hébergement d'images|
|Cartographie|**Google Maps SDK** + Geolocator|Carte et position|
|Médias|image\_picker, flutter\_image\_compress|Photo et compression|

### 7.3 Principe d'architecture : les dépôts de données

Les écrans ne parlent jamais directement à Firebase. Ils passent par des **interfaces** (`AuthRepository`, `ReportsRepository`, `ProfileRepository`, `InsightsRepository`, `AdminRepository`). Chacune a deux implémentations :

* une **version démonstration** (données fictives, utile pour le développement de l'interface) ;
* une **version Firebase / Firestore** (production).

Le choix se fait en une ligne dans `main()`. Cette séparation permet de changer le backend sans modifier les écrans.

### 7.4 Arborescence

```text
lib/
 ├── main.dart                 # Point d'entrée, initialisation Firebase, services
 ├── firebase\_options.dart     # Configuration Firebase (générée)
 ├── core/
 │   ├── theme/                # Couleurs, typographie, ombres (design tokens Figma)
 │   ├── models/               # Report, Comment, AppNotification, AdminReport...
 │   ├── data/                 # Interfaces + implémentations Mock et Firebase
 │   ├── services/             # Services (localisation, photos, événements)
 │   └── state/                # Profil, observateurs temps réel (signalements, notifications)
 ├── shared/                   # Widgets réutilisables (cartes, badges, boutons, toasts)
 └── features/
     ├── onboarding/           # Introduction en 3 écrans
     ├── auth/                 # Connexion, inscription, vérification e-mail
     ├── home/                 # Coque de l'application et navigation
     ├── map/                  # Carte Google Maps
     ├── new\_report/           # Formulaire de signalement
     ├── urgent/               # Signalement urgent
     ├── my\_area/              # Espace personnel
     ├── report\_detail/        # Détail, commentaires, photo plein écran
     ├── notifications/        # Notifications
     ├── stats/ badges/ categories/   # Statistiques, badges, catégories
     ├── profile\_edit/ settings/      # Profil et paramètres
     ├── admin/                # Espace agent (accès protégé)
     └── dashboard/            # Tableau de bord grand écran
```

\---

## 8\. Modèle de données

Base **Cloud Firestore** (NoSQL, documents et sous-collections).

```mermaid
erDiagram
    USERS ||--o{ REPORTS : "crée"
    USERS ||--o{ NOTIFICATIONS : "reçoit"
    REPORTS ||--o{ COMMENTS : "contient"
    REPORTS ||--o{ SUPPORTS : "reçoit"
    REPORTS ||--o{ RATINGS : "évalué par"
    TEAMS ||--o{ REPORTS : "traite"
    USERS {
        string uid PK
        string name
        string email
        string phone
        string role
        int points
    }
    REPORTS {
        string id PK
        string authorUid FK
        string category
        string title
        string description
        string address
        double latitude
        double longitude
        string status
        string trackingNumber
        string photoUrl
        bool urgent
        string teamName
        timestamp createdAt
    }
    COMMENTS {
        string id PK
        string authorUid FK
        string text
        array likedBy
        bool isOfficial
    }
    NOTIFICATIONS {
        string id PK
        string text
        string tone
        bool isRead
        timestamp createdAt
    }
    TEAMS {
        string id PK
        string name
        string service
        int members
        bool available
    }
```

|Collection|Contenu|
|-|-|
|`users/{uid}`|Profil : nom, e-mail, téléphone, **rôle** (`citizen`, `agent`, `admin`), points.|
|`users/{uid}/notifications`|Notifications du citoyen.|
|`reports/{id}`|Signalements. Statut : `reported`, `inProgress`, `resolved`.|
|`reports/{id}/comments`|Commentaires et mentions « j'aime ».|
|`reports/{id}/supports/{uid}`|Un document par utilisateur qui soutient.|
|`reports/{id}/ratings/{uid}`|Évaluation de la résolution (1 à 5).|
|`teams/{id}`|Équipes municipales.|
|`abuse\_reports/{id}`|Signalements de contenu abusif.|

**Choix de conception :** le nombre de soutiens est compté à la lecture (et non stocké), les points et badges sont calculés à partir des signalements, et le numéro de suivi (ex. `CA-7K2M9X`) est dérivé de l'identifiant du document. Cela évite d'écrire des compteurs et garantit la cohérence sans serveur dédié.

\---

## 9\. Sécurité

|Mesure|Description|
|-|-|
|**Authentification**|Firebase Auth : e-mail vérifié, mots de passe gérés par Google, connexion Google.|
|**Rôles**|Le champ `role` ne peut être modifié que depuis la console Firebase : un utilisateur ne peut pas se promouvoir agent.|
|**Règles Firestore**|Lecture réservée aux utilisateurs connectés. Un citoyen ne modifie que ses propres données, et pas un signalement résolu. Seuls les agents modifient le statut d'un signalement ou gèrent les équipes. Les « j'aime » sont limités à son propre identifiant.|
|**Espace agent**|Contrôle du rôle, puis **ressaisie du mot de passe** (ré-authentification, valable 15 min).|
|**Vérification anti-robot**|Grille d'icônes à l'inscription, à la réinitialisation du mot de passe, et après 3 échecs de connexion. C'est un filtre d'interface, complété par App Check côté serveur.|
|**App Check**|Activé (mode supervision) : Firebase vérifie que les requêtes proviennent de l'application.|
|**Secrets**|La clé Google Maps est stockée dans `android/secrets.properties` (ignoré par Git). Aucun secret serveur n'est présent dans l'application. Les clés Firebase sont des identifiants publics, protégées par les règles et App Check.|

\---

## 10\. Interface et design

L'interface reproduit un prototype Figma avec des thèmes clair et sombre.

|Élément Figma|Implémentation Flutter|
|-|-|
|Styles de couleur (`CityAlert/Light/\*`, `Dark/\*`)|`CityAlertColors.light` / `.dark`|
|Styles de texte (`Display` → `Caption strong`)|`AppText.\*`|
|Effet d'élévation|`AppShadows.elevation1`|
|Cartes, badges de statut, liste de signalements|`SurfaceCard`, `StatusBadge`, `ReportCard`|
|États vide et chargement|`EmptyStateCard`, `SkeletonCard`|
|Navigation du bas|`CityBottomNav`|
|Marqueurs de carte|`MarkerIconFactory`, `MapFilterChips`|
|Boutons|`CityButton` (primaire / secondaire)|
|Notifications flottantes|`CityToast` (remplace les SnackBars)|

États complétés par rapport à la maquette : puces de filtre sélectionnées, capture photo (reprendre / galerie), boutons en chargement, erreurs de formulaire, champs désactivés.

\---

## 11\. Installation et configuration

### 11.1 Prérequis

* Flutter SDK 3.x (Dart 3) et Android Studio ou VS Code.
* Un appareil Android ou un émulateur (un téléphone réel est recommandé pour la caméra et le GPS).
* Un compte Google (Firebase, Google Cloud) et un compte Cloudinary gratuit.

### 11.2 Installation

```bash
git clone https://github.com/<votre-compte>/cityalert.git
cd cityalert
flutter pub get
```

### 11.3 Firebase

1. Créer un projet sur la [console Firebase](https://console.firebase.google.com).
2. Activer **Authentication** (e-mail / mot de passe, et Google) et créer une base **Cloud Firestore** (mode production).
3. Relier l'application :

```bash
   dart pub global activate flutterfire\_cli
   flutterfire configure
   ```

   Cela génère `lib/firebase\_options.dart` et `android/app/google-services.json`.

4. Publier les **règles de sécurité** Firestore : copier le contenu de `firestore.rules` (à la racine du dépôt) dans **Firestore → Règles**, puis *Publier*.
5. Pour Google Sign-In, ajouter l'empreinte **SHA-1** de la clé de signature dans les paramètres du projet, puis télécharger de nouveau `google-services.json`.

### 11.4 Clé Google Maps (obligatoire pour la carte)

1. Activer **Maps SDK for Android** dans Google Cloud et créer une clé API, restreinte au nom de package et au SHA-1.
2. Copier le modèle et renseigner la clé (le fichier réel n'est jamais envoyé sur Git) :

```bash
   cp android/secrets.properties.example android/secrets.properties
   ```

```properties
   MAPS\_API\_KEY=VOTRE\_CLE\_ICI
   ```

### 11.5 Photos (Cloudinary)

1. Créer un compte gratuit, noter le **Cloud name**.
2. Créer un *upload preset* nommé `cityalert\_unsigned` en mode **Unsigned**, avec dossier `cityalert`.
3. Renseigner le *Cloud name* dans `lib/core/services/photo\_uploader.dart`.

### 11.6 Créer un agent

Dans la console Firebase : **Firestore → users → document de l'utilisateur**, puis mettre le champ `role` à `agent` (ou `admin`). L'entrée « Espace agent » apparaît alors dans les paramètres de ce compte.

### 11.7 Lancer l'application

```bash
flutter run
```

### 11.8 Permissions Android

Internet, appareil photo, localisation précise et approximative (déclarées dans `AndroidManifest.xml`).

\---

## 12\. Cahier de recette (tests)

|N°|Scénario|Résultat attendu|
|-|-|-|
|T1|Inscription avec vérification anti-robot, puis clic sur le lien reçu par e-mail.|Compte créé, accès à l'application après vérification.|
|T2|Connexion avec un mauvais mot de passe 4 fois.|Messages d'erreur, puis grille anti-robot à la 4ᵉ tentative.|
|T3|Connexion avec Google.|Accès à l'application, profil créé dans Firestore.|
|T4|Créer un signalement avec photo et GPS.|Signalement visible sur la carte et dans « Mon espace ».|
|T5|Un second compte consulte la carte.|Le signalement apparaît sans relancer l'application.|
|T6|Soutenir et commenter depuis le second compte.|Compteur de soutiens mis à jour, le premier compte reçoit une notification en direct.|
|T7|Envoyer un signalement urgent.|Numéro de suivi réel, affichage prioritaire côté agent.|
|T8|Citoyen ordinaire cherche l'espace agent.|Entrée absente ; accès direct refusé.|
|T9|Agent : mot de passe, assignation d'équipe, résolution.|Statut mis à jour, citoyen notifié, badge « Œil de lynx » débloqué.|
|T10|Ouvrir « Modifier la description » et enregistrer sans changer le texte.|Aucune erreur, aucune écriture inutile.|
|T11|Bouton retour sur la carte.|L'application passe en arrière-plan et reste dans le même état.|
|T12|Changer de thème, clair / sombre.|Interface cohérente dans les deux thèmes.|

\---

## 13\. Déroulement du projet

|Phase|Contenu|
|-|-|
|1. Analyse et conception|Étude du besoin, maquettes Figma, choix techniques.|
|2. Développement de l'interface|Reproduction des écrans, thèmes, composants réutilisables, données de démonstration.|
|3. Backend|Firebase Auth, Firestore, règles de sécurité, photos, Google Sign-In.|
|4. Fonctions avancées|Temps réel, notifications, espace agent, statistiques, badges, signalement urgent.|
|5. Sécurité et finition|App Check, vérification anti-robot, gestion des secrets, correction des anomalies.|
|6. Tests et documentation|Cahier de recette, ce document.|

\---

## 14\. Limites et perspectives

**Limites actuelles**

* Pas de notification *push* application fermée (nécessite Cloud Functions, offre payante).
* Les signalements urgents réutilisent l'icône d'une catégorie existante côté citoyen, et seules trois catégories de signalement sont proposées.
* La liste des quartiers du classement regroupe par ville, car l'adresse enregistrée ne contient pas de quartier.
* Les statistiques sont calculées par l'application ; à grande échelle il faudrait des agrégats côté serveur.
* Les photos supprimées avec un signalement restent sur Cloudinary.

**Perspectives**

* Notifications push (Firebase Cloud Messaging + Cloud Functions).
* Application iOS et tableau de bord web pour la mairie.
* Champ « quartier », davantage de catégories et d'équipes.
* Mode d'application strict de App Check après publication sur Google Play.
* Numéros de suivi séquentiels et compteurs côté serveur.

\---

## 15\. Livrables

* Code source de l'application (ce dépôt).
* Ce cahier des charges (`README.md`).
* Règles de sécurité Firestore (`firestore.rules`).
* Application Android (APK) de démonstration.
* Rapport de projet et présentation \[à compléter si demandé].

