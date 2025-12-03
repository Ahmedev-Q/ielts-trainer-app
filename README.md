# IELTS Trainer App

![Godot Engine Badge](https://img.shields.io/badge/Built%20with-Godot%20Engine-478CBF?style=flat&logo=godot-engine&logoColor=white)

## 🚀 Short Description

The **IELTS Trainer App** is an interactive, feature-rich prototype built with the Godot Engine and GDScript, designed to demonstrate advanced technical concepts for a comprehensive IELTS preparation platform. It focuses on delivering a highly dynamic and adaptive learning experience, primarily for the Writing and Reading sections.

## 📺 Live Demo

[INSERT A GIF OR SHORT VIDEO DEMO HERE(soon)]

## ✨ Key Features

The application is engineered with a focus on modularity, data-driven design, and advanced user interaction:

*   **🗺️ Dynamic Curriculum Map:** A visually engaging, game-like map system that dynamically loads course structure, tracks player progress, and manages the locking/unlocking of stages based on completion status (The Pathfinder System).
*   **✍️ Modular Typing Engine:** A highly refactored, multi-component architecture separating concerns into `TypingEngine`, `StatsTracker`, and `TypingUI`. This allows for robust, real-time tracking of WPM, accuracy, and detailed error analysis.
*   **⚙️ Advanced Custom Lesson Generation:** A powerful system that allows users to generate custom typing lessons by:
    *   Selecting specific characters (case-sensitive) to practice.
    *   Pasting external text for immediate practice.
    *   Dynamically generating text based on selected characters, numbers, and punctuation, using a smart prioritization logic for word selection.
*   **❓ Integrated Quiz System:** A flexible, data-driven system for multiple-choice quizzes, complete with a dedicated **Analytical Results Page** that provides detailed performance analysis by question type and offers educational explanations for incorrect answers.
*   **📊 Smart Results & Progression:** A dynamic results screen that adapts its call-to-action (e.g., "Enter Level," "Retry," "Next Lesson") based on the session context (entry test vs. regular lesson) and automatically manages the user's progression through the curriculum.
*   **🔊 Seamless Audio Experience:** A centralized `AudioManager` with smooth audio transitions (volume dipping) and dynamic volume control to enhance focus during lessons and provide a polished user experience.
*   **💾 Robust Player Progress System:** Reliable saving and loading of player progress (completed stages, unlocked levels) using a dedicated data management system, ensuring persistence across sessions.

## 🛠️ Tech Stack

The entire application is built on a single, unified technology stack:

*   **Godot Engine** (Core Engine)
*   **GDScript** (Programming Language)

## 🚧 Current Status

The project is currently a **Functional Prototype (Pre-Alpha)**, version **0.3.6**. It serves as a proof-of-concept for the core technical architecture, demonstrating a complete, end-to-end user flow from curriculum selection to lesson completion and results analysis. Development is ongoing to expand content and refine existing features.

## 🎯 Future Goals

The roadmap for the IELTS Trainer App includes:

*   Implementing a full, comprehensive IELTS curriculum across all levels.
*   Adding AI-powered writing correction and feedback features.
*   Expanding to other language sections (Listening, Speaking, and Reading comprehension).
*   Developing advanced "Boss Level" challenges to test cumulative skills.

## 🚀 Getting Started

To run this project locally, you will need the Godot Engine installed.

1.  **Clone the repository:**
   git clone 
    ```bash
    https://github.com/Ahmedev-Q/ielts-prep-app/tree/main/src
    ```
3.  **Download Godot Engine:**
    Ensure you have **Godot Engine version 4.3 or later** installed.
4.  **Open the Project:**
    *   Launch the Godot Engine editor.
    *   Click **"Import"** and navigate to the cloned project directory.
    *   Select the `project.godot` file to import the project.
5.  **Run the Application:**
    *   Once imported, open the project in the editor.
    *   Press the **"Run Project"** button (F5) to start the application.

**Note:** The project relies on several JSON and CSV files for data, which are included in the repository. No external dependencies are required beyond the Godot Engine itself.
