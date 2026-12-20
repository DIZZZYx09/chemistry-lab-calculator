# DIZZZY Chemistry Lab Calculator

An offline-first scientific laboratory companion built with Flutter and Dart for analytical and physical chemistry calculations, matrix-based chemical equation balancing, interactive periodic table exploration, PDF lab-report generation, and Appwrite cloud synchronization.

## Features
- **Solutions Calculators:** Molarity ($M = n/V$ and $M = m / (M_r \cdot V)$) with $\text{mL} \leftrightarrow \text{L}$ conversion, plus Dilution solver ($M_1V_1 = M_2V_2$).
- **Analysis Calculators:** Chemical formula Molar Mass parser (supports nested parentheses and hydrates like `Al2(SO4)3` and `CuSO4.5H2O`) with elemental mass-percentage bars, pH/pOH equilibrium solver at $25^{\circ}\text{C}$, and Nernst equation cell potential calculator ($E = E^{\circ} - \frac{RT}{nF}\ln Q$).
- **Chemical Equation Balancer:** Solves exact integer stoichiometric coefficients using Gaussian elimination over rational fractions.
- **Interactive Periodic Table:** 18-group IUPAC grid covering all 118 elements with Lanthanides (57–71) and Actinides (89–103), family color-coding, search, category filtering, and element detail cards.
- **PDF Lab-Report Export:** Select any subset of saved calculations to generate, preview, print, or share a formatted A4 PDF report.
- **Offline-First History & Appwrite Sync:** Saves calculations locally via `shared_preferences` and synchronizes records across devices using Appwrite Auth & TablesDB.
- **Theme Support:** Persistent Light and Dark Material 3 themes.

## Tech Stack
- **Frontend:** Flutter & Dart (Material 3)
- **Backend / Sync:** Appwrite (`appwrite` SDK — Auth & TablesDB)
- **Local Storage:** `shared_preferences`
- **Reporting:** `pdf` & `printing`
- **Testing:** `flutter_test` unit tests covering formulas, equation balancing, validation, and periodic table integrity

## Getting Started
1. Clone the repository:
   ```bash
   git clone [https://github.com/Dannytech04/chemistry-lab-calculator.git](https://github.com/Dannytech04/chemistry-lab-calculator.git)
   cd chemistry-lab-calculator