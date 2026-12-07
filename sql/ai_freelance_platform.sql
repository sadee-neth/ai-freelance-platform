-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 07, 2026 at 02:53 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `ai_freelance_platform`
--

DELIMITER $$
--
-- Procedures
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_get_client_project_summary` (IN `p_client_id` INT)   BEGIN
    SELECT
        p.project_id,
        p.title,
        p.budget,
        p.project_status,
        p.deadline,
        COUNT(DISTINCT pr.proposal_id) AS total_proposals,
        a.assignment_status,
        a.agreed_amount
    FROM projects p
    LEFT JOIN proposals pr ON p.project_id = pr.project_id
    LEFT JOIN assignments a ON p.project_id = a.project_id
    WHERE p.client_id = p_client_id
    GROUP BY
        p.project_id,
        p.title,
        p.budget,
        p.project_status,
        p.deadline,
        a.assignment_status,
        a.agreed_amount;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_record_payment` (IN `p_assignment_id` INT, IN `p_amount` DECIMAL(12,2), IN `p_payment_method` ENUM('bank_transfer','card','escrow_release','other'), IN `p_payment_status` ENUM('pending','completed','failed','refunded'))   BEGIN
    INSERT INTO payments (
        assignment_id,
        amount,
        payment_method,
        payment_status,
        paid_at
    )
    VALUES (
        p_assignment_id,
        p_amount,
        p_payment_method,
        p_payment_status,
        CASE WHEN p_payment_status = 'completed' THEN CURRENT_TIMESTAMP ELSE NULL END
    );
END$$

--
-- Functions
--
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_platform_fee` (`p_amount` DECIMAL(12,2)) RETURNS DECIMAL(12,2) DETERMINISTIC BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RETURN 0.00;
    END IF;
    RETURN ROUND(p_amount * 0.10, 2);
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `fn_remaining_assignment_balance` (`p_assignment_id` INT) RETURNS DECIMAL(12,2) READS SQL DATA BEGIN
    DECLARE v_agreed DECIMAL(12, 2) DEFAULT 0.00;
    DECLARE v_paid DECIMAL(12, 2) DEFAULT 0.00;

    SELECT IFNULL(agreed_amount, 0.00)
      INTO v_agreed
      FROM assignments
     WHERE assignment_id = p_assignment_id;

    SELECT IFNULL(SUM(amount), 0.00)
      INTO v_paid
      FROM payments
     WHERE assignment_id = p_assignment_id
       AND payment_status = 'completed';

    RETURN GREATEST(ROUND(v_agreed - v_paid, 2), 0.00);
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `ai_services`
--

CREATE TABLE `ai_services` (
  `service_id` int(11) NOT NULL,
  `service_title` varchar(140) NOT NULL,
  `domain` varchar(80) NOT NULL,
  `base_price` decimal(10,2) NOT NULL,
  `description` text DEFAULT NULL
) ;

--
-- Dumping data for table `ai_services`
--

INSERT INTO `ai_services` (`service_id`, `service_title`, `domain`, `base_price`, `description`) VALUES
(1, 'Custom RAG Knowledge-Base Chatbot', 'Generative AI', 800.00, 'End-to-end document Q&A assistant connected to company PDFs and databases.'),
(2, 'Real-Time Defect Detection Vision Pipeline', 'Computer Vision', 1200.00, 'Camera-based quality inspection model trained on custom product images.'),
(3, 'Sales & Inventory Demand Forecasting Model', 'Predictive ML', 950.00, 'Multi-horizon forecasting pipeline with automated weekly retraining.'),
(4, 'Multi-Agent Customer Support Automation', 'Generative AI', 1100.00, 'Tool-using AI agents for ticket triage, lookup, and drafting responses.'),
(5, 'Production ML API & Docker Deployment', 'AI Infrastructure', 650.00, 'Containerized REST/gRPC inference endpoint with latency monitoring.'),
(6, 'Multilingual Call-Center Speech Transcription', 'Audio AI', 900.00, 'Custom ASR pipeline with speaker separation and call summary output.'),
(7, 'E-Commerce Personalized Product Recommender', 'Applied ML', 1000.00, 'Real-time next-item recommendation API for online storefronts.'),
(8, 'LLM Security & Prompt-Injection Audit', 'AI Governance', 750.00, 'Comprehensive vulnerability testing and guardrail hardening for LLM apps.'),
(9, 'Warehouse Route & Fleet Policy Optimizer', 'Autonomous Systems', 1400.00, 'RL-based routing and dispatch policy simulator.'),
(10, 'Automated KPI & Anomaly Alert Dashboard', 'Data Engineering', 500.00, 'Automated ETL pipeline with ML anomaly detection alerts.');

-- --------------------------------------------------------

--
-- Table structure for table `ai_skills`
--

CREATE TABLE `ai_skills` (
  `skill_id` int(11) NOT NULL,
  `skill_name` varchar(100) NOT NULL,
  `category` varchar(80) NOT NULL,
  `description` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `ai_skills`
--

INSERT INTO `ai_skills` (`skill_id`, `skill_name`, `category`, `description`) VALUES
(1, 'Natural Language Processing', 'NLP & Text', 'Text classification, named entity recognition, and semantic search.'),
(2, 'LLM Fine-Tuning & RAG', 'Generative AI', 'Retrieval-augmented generation, LoRA fine-tuning, and vector databases.'),
(3, 'Computer Vision (PyTorch/OpenCV)', 'Computer Vision', 'Image segmentation, object detection, and video analytics.'),
(4, 'Time-Series Forecasting', 'Predictive ML', 'Demand, sales, and financial forecasting using statistical and deep models.'),
(5, 'MLOps & Model Deployment', 'AI Infrastructure', 'CI/CD for ML, FastAPI serving, Docker, and model monitoring.'),
(6, 'Speech-to-Text & Audio ML', 'Audio AI', 'Automatic speech recognition, diarization, and audio classification.'),
(7, 'Recommendation Systems', 'Applied ML', 'Matrix factorization, embedding retrieval, and ranking models.'),
(8, 'AI Safety & Adversarial Testing', 'AI Governance', 'Prompt injection defense, hallucination evaluation, and privacy audits.'),
(9, 'Reinforcement Learning', 'Autonomous Systems', 'Policy optimization and simulation environment training.'),
(10, 'Automated Data Pipelines & ETL', 'Data Engineering', 'Feature stores, data cleaning, and automated analytics workflows.');

-- --------------------------------------------------------

--
-- Table structure for table `assignments`
--

CREATE TABLE `assignments` (
  `assignment_id` int(11) NOT NULL,
  `project_id` int(11) NOT NULL,
  `freelancer_id` int(11) NOT NULL,
  `proposal_id` int(11) NOT NULL,
  `agreed_amount` decimal(12,2) NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date DEFAULT NULL,
  `assignment_status` enum('active','completed','disputed','cancelled') NOT NULL DEFAULT 'active'
) ;

--
-- Dumping data for table `assignments`
--

INSERT INTO `assignments` (`assignment_id`, `project_id`, `freelancer_id`, `proposal_id`, `agreed_amount`, `start_date`, `end_date`, `assignment_status`) VALUES
(1, 2, 1, 2, 8500.00, '0000-00-00', NULL, 'active'),
(2, 3, 2, 3, 7000.00, '0000-00-00', NULL, 'completed');

--
-- Triggers `assignments`
--
DELIMITER $$
CREATE TRIGGER `trg_assignments_set_project_in_progress` AFTER INSERT ON `assignments` FOR EACH ROW BEGIN
    IF NEW.assignment_status = 'active' THEN
        UPDATE projects
        SET project_status = 'in_progress'
        WHERE project_id = NEW.project_id
          AND project_status = 'open';
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `clients`
--

CREATE TABLE `clients` (
  `client_id` int(11) NOT NULL,
  `organization_name` varchar(150) NOT NULL,
  `industry` varchar(100) DEFAULT NULL,
  `website_url` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `clients`
--

INSERT INTO `clients` (`client_id`, `organization_name`, `industry`, `website_url`) VALUES
(11, 'NovaTech Solutions', 'Enterprise Software', 'https://novatech.lk'),
(12, 'FinPulse Analytics', 'FinTech', 'https://finpulse.io');

-- --------------------------------------------------------

--
-- Table structure for table `freelancers`
--

CREATE TABLE `freelancers` (
  `freelancer_id` int(11) NOT NULL,
  `headline` varchar(180) NOT NULL,
  `bio` text DEFAULT NULL,
  `hourly_rate` decimal(10,2) NOT NULL,
  `availability_status` enum('available','busy','unavailable') NOT NULL DEFAULT 'available',
  `avg_rating` decimal(3,2) NOT NULL DEFAULT 0.00
) ;

--
-- Dumping data for table `freelancers`
--

INSERT INTO `freelancers` (`freelancer_id`, `headline`, `bio`, `hourly_rate`, `availability_status`, `avg_rating`) VALUES
(1, 'Senior NLP & LLM Engineer', 'Builds RAG pipelines, domain chatbots, and fine-tuned transformer models.', 55.00, 'available', 4.90),
(2, 'Computer Vision Specialist', 'Experienced in YOLO object detection, medical imaging, and OCR systems.', 50.00, 'available', 4.80);

-- --------------------------------------------------------

--
-- Table structure for table `freelancer_services`
--

CREATE TABLE `freelancer_services` (
  `freelancer_id` int(11) NOT NULL,
  `service_id` int(11) NOT NULL,
  `custom_price` decimal(10,2) NOT NULL,
  `delivery_days` int(11) NOT NULL
) ;

--
-- Dumping data for table `freelancer_services`
--

INSERT INTO `freelancer_services` (`freelancer_id`, `service_id`, `custom_price`, `delivery_days`) VALUES
(1, 1, 850.00, 10),
(1, 4, 1150.00, 14),
(2, 2, 1250.00, 15);

-- --------------------------------------------------------

--
-- Table structure for table `freelancer_skills`
--

CREATE TABLE `freelancer_skills` (
  `freelancer_id` int(11) NOT NULL,
  `skill_id` int(11) NOT NULL,
  `proficiency_level` enum('beginner','intermediate','advanced','expert') NOT NULL,
  `years_experience` decimal(3,1) NOT NULL DEFAULT 0.0
) ;

--
-- Dumping data for table `freelancer_skills`
--

INSERT INTO `freelancer_skills` (`freelancer_id`, `skill_id`, `proficiency_level`, `years_experience`) VALUES
(1, 1, 'expert', 5.0),
(1, 2, 'expert', 3.5),
(2, 3, 'expert', 4.5);

-- --------------------------------------------------------

--
-- Table structure for table `payments`
--

CREATE TABLE `payments` (
  `payment_id` int(11) NOT NULL,
  `assignment_id` int(11) NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `payment_method` enum('bank_transfer','card','escrow_release','other') NOT NULL DEFAULT 'bank_transfer',
  `payment_status` enum('pending','completed','failed','refunded') NOT NULL DEFAULT 'pending',
  `paid_at` timestamp NULL DEFAULT NULL
) ;

--
-- Dumping data for table `payments`
--

INSERT INTO `payments` (`payment_id`, `assignment_id`, `amount`, `payment_method`, `payment_status`, `paid_at`) VALUES
(1, 1, 8500.00, 'bank_transfer', 'pending', NULL),
(2, 2, 7000.00, 'bank_transfer', 'completed', '2026-12-07 09:30:26');

--
-- Triggers `payments`
--
DELIMITER $$
CREATE TRIGGER `trg_payments_set_paid_at` BEFORE UPDATE ON `payments` FOR EACH ROW BEGIN
    IF NEW.payment_status = 'completed' AND NEW.paid_at IS NULL THEN
        SET NEW.paid_at = CURRENT_TIMESTAMP;
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `projects`
--

CREATE TABLE `projects` (
  `project_id` int(11) NOT NULL,
  `client_id` int(11) NOT NULL,
  `title` varchar(180) NOT NULL,
  `description` text NOT NULL,
  `budget` decimal(12,2) NOT NULL,
  `deadline` date NOT NULL,
  `project_status` enum('open','in_progress','completed','cancelled') NOT NULL DEFAULT 'open',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ;

--
-- Dumping data for table `projects`
--

INSERT INTO `projects` (`project_id`, `client_id`, `title`, `description`, `budget`, `deadline`, `project_status`, `created_at`) VALUES
(1, 11, 'Customer support chatbot', 'Chatbot that answers shipment and order queries.', 12000.00, '0000-00-00', 'open', '2026-12-07 09:20:28'),
(2, 12, 'Product image classifier', 'Classify shelf photos into product categories.', 9000.00, '0000-00-00', 'in_progress', '2026-12-07 09:20:28'),
(3, 11, 'Sales forecasting model', 'Monthly demand forecast across regional depots.', 7000.00, '0000-00-00', 'completed', '2026-12-07 09:20:28');

-- --------------------------------------------------------

--
-- Table structure for table `project_requirements`
--

CREATE TABLE `project_requirements` (
  `requirement_id` int(11) NOT NULL,
  `project_id` int(11) NOT NULL,
  `skill_id` int(11) NOT NULL,
  `min_proficiency` enum('beginner','intermediate','advanced','expert') NOT NULL DEFAULT 'intermediate',
  `requirement_notes` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `proposals`
--

CREATE TABLE `proposals` (
  `proposal_id` int(11) NOT NULL,
  `project_id` int(11) NOT NULL,
  `freelancer_id` int(11) NOT NULL,
  `proposed_amount` decimal(12,2) NOT NULL,
  `estimated_days` int(11) NOT NULL,
  `cover_letter` text DEFAULT NULL,
  `proposal_status` enum('submitted','accepted','rejected','withdrawn') NOT NULL DEFAULT 'submitted',
  `submitted_at` timestamp NOT NULL DEFAULT current_timestamp()
) ;

--
-- Dumping data for table `proposals`
--

INSERT INTO `proposals` (`proposal_id`, `project_id`, `freelancer_id`, `proposed_amount`, `estimated_days`, `cover_letter`, `proposal_status`, `submitted_at`) VALUES
(1, 1, 2, 11000.00, 14, 'I have built production support chatbots with strong accuracy.', 'submitted', '2026-12-07 09:20:49'),
(2, 2, 1, 8500.00, 10, 'Experienced in image classification pipelines and ready to start.', 'accepted', '2026-12-07 09:20:49'),
(3, 3, 2, 7000.00, 7, 'Strong background in time-series forecasting and evaluation.', 'accepted', '2026-12-07 09:20:49');

-- --------------------------------------------------------

--
-- Table structure for table `reviews`
--

CREATE TABLE `reviews` (
  `review_id` int(11) NOT NULL,
  `assignment_id` int(11) NOT NULL,
  `reviewer_id` int(11) NOT NULL,
  `reviewee_id` int(11) NOT NULL,
  `rating` int(11) NOT NULL,
  `comment` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ;

--
-- Dumping data for table `reviews`
--

INSERT INTO `reviews` (`review_id`, `assignment_id`, `reviewer_id`, `reviewee_id`, `rating`, `comment`, `created_at`) VALUES
(1, 2, 11, 2, 5, 'Accurate model and delivered ahead of schedule.', '2026-12-07 09:20:49');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `user_id` int(11) NOT NULL,
  `full_name` varchar(120) NOT NULL,
  `email` varchar(150) NOT NULL,
  `role` enum('freelancer','client','admin','manager') NOT NULL,
  `account_status` enum('active','suspended','inactive') NOT NULL DEFAULT 'active',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`user_id`, `full_name`, `email`, `role`, `account_status`, `created_at`) VALUES
(1, 'Kavindi Perera', 'kavindi.perera@aifreelance.lk', 'freelancer', 'active', '2026-12-06 19:42:53'),
(2, 'Dinuka Fernando', 'dinuka.fernando@aifreelance.lk', 'freelancer', 'active', '2026-12-06 19:42:53'),
(11, 'Roshan De Silva', 'roshan@novatech.lk', 'client', 'active', '2026-12-06 19:42:53'),
(12, 'Anushka Mendis', 'anushka@finpulse.io', 'client', 'active', '2026-12-06 19:42:53'),
(21, 'System Admin', 'admin@aifreelance.lk', 'admin', 'active', '2026-12-06 19:42:53'),
(22, 'Platform Manager', 'manager@aifreelance.lk', 'manager', 'active', '2026-12-06 19:42:53');

-- --------------------------------------------------------

--
-- Stand-in structure for view `v_active_assignments_overview`
-- (See below for the actual view)
--
CREATE TABLE `v_active_assignments_overview` (
`assignment_id` int(11)
,`project_title` varchar(180)
,`client_organization` varchar(150)
,`freelancer_name` varchar(120)
,`agreed_amount` decimal(12,2)
,`estimated_platform_fee` decimal(12,2)
,`remaining_balance` decimal(12,2)
,`assignment_status` enum('active','completed','disputed','cancelled')
,`start_date` date
,`end_date` date
);

-- --------------------------------------------------------

--
-- Stand-in structure for view `v_freelancer_skill_catalog`
-- (See below for the actual view)
--
CREATE TABLE `v_freelancer_skill_catalog` (
`freelancer_id` int(11)
,`freelancer_name` varchar(120)
,`hourly_rate` decimal(10,2)
,`availability_status` enum('available','busy','unavailable')
,`skill_name` varchar(100)
,`skill_category` varchar(80)
,`proficiency_level` enum('beginner','intermediate','advanced','expert')
,`years_experience` decimal(3,1)
);

-- --------------------------------------------------------

--
-- Structure for view `v_active_assignments_overview`
--
DROP TABLE IF EXISTS `v_active_assignments_overview`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `v_active_assignments_overview`  AS SELECT `a`.`assignment_id` AS `assignment_id`, `p`.`title` AS `project_title`, `c`.`organization_name` AS `client_organization`, `u_free`.`full_name` AS `freelancer_name`, `a`.`agreed_amount` AS `agreed_amount`, `fn_platform_fee`(`a`.`agreed_amount`) AS `estimated_platform_fee`, `fn_remaining_assignment_balance`(`a`.`assignment_id`) AS `remaining_balance`, `a`.`assignment_status` AS `assignment_status`, `a`.`start_date` AS `start_date`, `a`.`end_date` AS `end_date` FROM ((((`assignments` `a` join `projects` `p` on(`a`.`project_id` = `p`.`project_id`)) join `clients` `c` on(`p`.`client_id` = `c`.`client_id`)) join `freelancers` `f` on(`a`.`freelancer_id` = `f`.`freelancer_id`)) join `users` `u_free` on(`f`.`freelancer_id` = `u_free`.`user_id`)) ;

-- --------------------------------------------------------

--
-- Structure for view `v_freelancer_skill_catalog`
--
DROP TABLE IF EXISTS `v_freelancer_skill_catalog`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `v_freelancer_skill_catalog`  AS SELECT `f`.`freelancer_id` AS `freelancer_id`, `u`.`full_name` AS `freelancer_name`, `f`.`hourly_rate` AS `hourly_rate`, `f`.`availability_status` AS `availability_status`, `s`.`skill_name` AS `skill_name`, `s`.`category` AS `skill_category`, `fs`.`proficiency_level` AS `proficiency_level`, `fs`.`years_experience` AS `years_experience` FROM (((`freelancers` `f` join `users` `u` on(`f`.`freelancer_id` = `u`.`user_id`)) join `freelancer_skills` `fs` on(`f`.`freelancer_id` = `fs`.`freelancer_id`)) join `ai_skills` `s` on(`fs`.`skill_id` = `s`.`skill_id`)) ;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `ai_services`
--
ALTER TABLE `ai_services`
  ADD PRIMARY KEY (`service_id`),
  ADD UNIQUE KEY `service_title` (`service_title`);

--
-- Indexes for table `ai_skills`
--
ALTER TABLE `ai_skills`
  ADD PRIMARY KEY (`skill_id`),
  ADD UNIQUE KEY `skill_name` (`skill_name`);

--
-- Indexes for table `assignments`
--
ALTER TABLE `assignments`
  ADD PRIMARY KEY (`assignment_id`),
  ADD UNIQUE KEY `project_id` (`project_id`),
  ADD UNIQUE KEY `proposal_id` (`proposal_id`),
  ADD KEY `fk_assign_freelancer` (`freelancer_id`);

--
-- Indexes for table `clients`
--
ALTER TABLE `clients`
  ADD PRIMARY KEY (`client_id`);

--
-- Indexes for table `freelancers`
--
ALTER TABLE `freelancers`
  ADD PRIMARY KEY (`freelancer_id`);

--
-- Indexes for table `freelancer_services`
--
ALTER TABLE `freelancer_services`
  ADD PRIMARY KEY (`freelancer_id`,`service_id`),
  ADD KEY `fk_fsv_service` (`service_id`);

--
-- Indexes for table `freelancer_skills`
--
ALTER TABLE `freelancer_skills`
  ADD PRIMARY KEY (`freelancer_id`,`skill_id`),
  ADD KEY `fk_fs_skill` (`skill_id`);

--
-- Indexes for table `payments`
--
ALTER TABLE `payments`
  ADD PRIMARY KEY (`payment_id`),
  ADD KEY `fk_pay_assignment` (`assignment_id`);

--
-- Indexes for table `projects`
--
ALTER TABLE `projects`
  ADD PRIMARY KEY (`project_id`),
  ADD KEY `fk_project_client` (`client_id`);

--
-- Indexes for table `project_requirements`
--
ALTER TABLE `project_requirements`
  ADD PRIMARY KEY (`requirement_id`),
  ADD UNIQUE KEY `uq_project_skill` (`project_id`,`skill_id`),
  ADD KEY `fk_pr_skill` (`skill_id`);

--
-- Indexes for table `proposals`
--
ALTER TABLE `proposals`
  ADD PRIMARY KEY (`proposal_id`),
  ADD UNIQUE KEY `uq_project_freelancer_proposal` (`project_id`,`freelancer_id`),
  ADD KEY `fk_prop_freelancer` (`freelancer_id`);

--
-- Indexes for table `reviews`
--
ALTER TABLE `reviews`
  ADD PRIMARY KEY (`review_id`),
  ADD UNIQUE KEY `uq_assignment_reviewer` (`assignment_id`,`reviewer_id`),
  ADD KEY `fk_rev_reviewer` (`reviewer_id`),
  ADD KEY `fk_rev_reviewee` (`reviewee_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`user_id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `ai_services`
--
ALTER TABLE `ai_services`
  MODIFY `service_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ai_skills`
--
ALTER TABLE `ai_skills`
  MODIFY `skill_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `assignments`
--
ALTER TABLE `assignments`
  MODIFY `assignment_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `payments`
--
ALTER TABLE `payments`
  MODIFY `payment_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `projects`
--
ALTER TABLE `projects`
  MODIFY `project_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `project_requirements`
--
ALTER TABLE `project_requirements`
  MODIFY `requirement_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `proposals`
--
ALTER TABLE `proposals`
  MODIFY `proposal_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `reviews`
--
ALTER TABLE `reviews`
  MODIFY `review_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `user_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=23;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `assignments`
--
ALTER TABLE `assignments`
  ADD CONSTRAINT `fk_assign_freelancer` FOREIGN KEY (`freelancer_id`) REFERENCES `freelancers` (`freelancer_id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_assign_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_assign_proposal` FOREIGN KEY (`proposal_id`) REFERENCES `proposals` (`proposal_id`) ON UPDATE CASCADE;

--
-- Constraints for table `clients`
--
ALTER TABLE `clients`
  ADD CONSTRAINT `fk_client_user` FOREIGN KEY (`client_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `freelancers`
--
ALTER TABLE `freelancers`
  ADD CONSTRAINT `fk_freelancer_user` FOREIGN KEY (`freelancer_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `freelancer_services`
--
ALTER TABLE `freelancer_services`
  ADD CONSTRAINT `fk_fsv_freelancer` FOREIGN KEY (`freelancer_id`) REFERENCES `freelancers` (`freelancer_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_fsv_service` FOREIGN KEY (`service_id`) REFERENCES `ai_services` (`service_id`) ON UPDATE CASCADE;

--
-- Constraints for table `freelancer_skills`
--
ALTER TABLE `freelancer_skills`
  ADD CONSTRAINT `fk_fs_freelancer` FOREIGN KEY (`freelancer_id`) REFERENCES `freelancers` (`freelancer_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_fs_skill` FOREIGN KEY (`skill_id`) REFERENCES `ai_skills` (`skill_id`) ON UPDATE CASCADE;

--
-- Constraints for table `payments`
--
ALTER TABLE `payments`
  ADD CONSTRAINT `fk_pay_assignment` FOREIGN KEY (`assignment_id`) REFERENCES `assignments` (`assignment_id`) ON UPDATE CASCADE;

--
-- Constraints for table `projects`
--
ALTER TABLE `projects`
  ADD CONSTRAINT `fk_project_client` FOREIGN KEY (`client_id`) REFERENCES `clients` (`client_id`) ON UPDATE CASCADE;

--
-- Constraints for table `project_requirements`
--
ALTER TABLE `project_requirements`
  ADD CONSTRAINT `fk_pr_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_pr_skill` FOREIGN KEY (`skill_id`) REFERENCES `ai_skills` (`skill_id`) ON UPDATE CASCADE;

--
-- Constraints for table `proposals`
--
ALTER TABLE `proposals`
  ADD CONSTRAINT `fk_prop_freelancer` FOREIGN KEY (`freelancer_id`) REFERENCES `freelancers` (`freelancer_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_prop_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `reviews`
--
ALTER TABLE `reviews`
  ADD CONSTRAINT `fk_rev_assignment` FOREIGN KEY (`assignment_id`) REFERENCES `assignments` (`assignment_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_rev_reviewee` FOREIGN KEY (`reviewee_id`) REFERENCES `users` (`user_id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_rev_reviewer` FOREIGN KEY (`reviewer_id`) REFERENCES `users` (`user_id`) ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
