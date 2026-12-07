# AI Freelance Hub (PUSL2019)

A web-based AI freelancing platform built with HTML, CSS, JavaScript, PHP, and MySQL. Clients can post AI projects, freelancers can submit proposals in LKR, and admins/managers can track users, skills, and project analytics.

## Folder Contents

* `public/index.html` — Single-file frontend application
* `php/db.php` — MySQL database connection configuration
* `php/api.php` — Backend API handling projects, proposals, assignments, payments, reviews, and skills
* `sql/ai_freelance_platform.sql` — MySQL database schema, constraints, procedures, and sample records

## How to Run Locally (XAMPP)

1. Start **Apache** and **MySQL** in the XAMPP Control Panel.
2. Place this project folder inside `C:\xampp\htdocs\ai_freelance`.
3. Open `http://localhost/phpmyadmin`, create a database named `ai_freelance_platform`, and import `sql/ai_freelance_platform.sql`.
4. Confirm the database settings in `php/db.php` (`localhost`, user `root`, empty password `""`, database `ai_freelance_platform`).
5. Open `http://localhost/ai_freelance/public/index.html` in your browser.

## Demo Accounts

Use the **Signed in as** dropdown in the top bar to switch between the 6 sample accounts (2 clients, 2 freelancers, 1 admin, and 1 manager) and test each workflow.
