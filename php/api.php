<?php
require_once 'db.php';

$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $action = $_GET['action'] ?? 'state';

    if ($action === 'state') {
        $data = [
            'ok' => true,
            'users' => [],
            'skills' => [],
            'projects' => [],
            'proposals' => [],
            'payments' => [],
            'reviews' => []
        ];

        $res = $conn->query("SELECT user_id AS id, full_name AS name, role, '' AS bio FROM users ORDER BY user_id ASC");
        while ($row = $res->fetch_assoc()) {
            $data['users'][] = $row;
        }

        $checkSkills = $conn->query("SHOW TABLES LIKE 'skills'");
        if ($checkSkills && $checkSkills->num_rows > 0) {
            $res = $conn->query("SELECT skill_name FROM skills ORDER BY skill_name ASC");
            while ($row = $res->fetch_assoc()) {
                $data['skills'][] = $row['skill_name'];
            }
        }
        if (empty($data['skills'])) {
            $data['skills'] = ['NLP', 'Computer Vision', 'Machine Learning', 'Data Analysis', 'Chatbots'];
        }

        $res = $conn->query("
            SELECT
                p.project_id AS id,
                p.client_id AS clientId,
                p.title,
                p.description AS `desc`,
                p.budget,
                p.project_status AS status,
                a.freelancer_id AS freelancerId
            FROM projects p
            LEFT JOIN assignments a ON a.project_id = p.project_id
            ORDER BY p.project_id DESC
        ");
        while ($row = $res->fetch_assoc()) {
            $row['budget'] = (float)$row['budget'];
            $row['skill'] = $data['skills'][0] ?? 'Machine Learning';
            $data['projects'][] = $row;
        }

        $res = $conn->query("
            SELECT
                proposal_id AS id,
                project_id AS projectId,
                freelancer_id AS freelancerId,
                proposed_amount AS bid,
                cover_letter AS msg,
                proposal_status AS status
            FROM proposals
            ORDER BY proposal_id DESC
        ");
        while ($row = $res->fetch_assoc()) {
            $row['bid'] = (float)$row['bid'];
            $data['proposals'][] = $row;
        }

        $res = $conn->query("
            SELECT
                py.payment_id AS id,
                a.project_id AS projectId,
                py.amount,
                py.payment_status AS status
            FROM payments py
            JOIN assignments a ON a.assignment_id = py.assignment_id
            ORDER BY py.payment_id DESC
        ");
        while ($row = $res->fetch_assoc()) {
            $row['amount'] = (float)$row['amount'];
            $data['payments'][] = $row;
        }

        $res = $conn->query("
            SELECT
                r.review_id AS id,
                a.project_id AS projectId,
                r.rating,
                r.comment AS text
            FROM reviews r
            JOIN assignments a ON a.assignment_id = r.assignment_id
            ORDER BY r.review_id DESC
        ");
        while ($row = $res->fetch_assoc()) {
            $row['rating'] = (int)$row['rating'];
            $data['reviews'][] = $row;
        }

        echo json_encode($data);
        exit;
    }

    http_response_code(400);
    echo json_encode(['ok' => false, 'error' => 'Unsupported GET action']);
    exit;
}

if ($method === 'POST') {
    $input = json_decode(file_get_contents('php://input'), true);
    if (!is_array($input)) {
        $input = $_POST;
    }

    $action = $input['action'] ?? '';

    if ($action === 'post_project') {
        $clientId = (int)($input['clientId'] ?? 0);
        $title    = trim($input['title'] ?? '');
        $desc     = trim($input['desc'] ?? '');
        $budget   = (float)($input['budget'] ?? 0);

        if ($clientId <= 0 || strlen($title) < 5 || strlen($desc) < 15 || $budget <= 0) {
            http_response_code(422);
            echo json_encode(['ok' => false, 'error' => 'Invalid project fields']);
            exit;
        }

        $stmt = $conn->prepare("INSERT INTO projects (client_id, title, description, budget, project_status) VALUES (?, ?, ?, ?, 'open')");
        $stmt->bind_param("issd", $clientId, $title, $desc, $budget);
        if (!$stmt->execute()) {
            http_response_code(500);
            echo json_encode(['ok' => false, 'error' => $stmt->error]);
            exit;
        }
        $newId = $stmt->insert_id;
        $stmt->close();

        echo json_encode(['ok' => true, 'id' => $newId]);
        exit;
    }

    if ($action === 'submit_proposal') {
        $projectId    = (int)($input['projectId'] ?? 0);
        $freelancerId = (int)($input['freelancerId'] ?? 0);
        $bid          = (float)($input['bid'] ?? 0);
        $msg          = trim($input['msg'] ?? '');

        if ($projectId <= 0 || $freelancerId <= 0 || $bid <= 0 || strlen($msg) < 10) {
            http_response_code(422);
            echo json_encode(['ok' => false, 'error' => 'Invalid proposal fields']);
            exit;
        }

        $stmt = $conn->prepare("INSERT INTO proposals (project_id, freelancer_id, proposed_amount, cover_letter, proposal_status) VALUES (?, ?, ?, ?, 'pending')");
        $stmt->bind_param("iids", $projectId, $freelancerId, $bid, $msg);
        if (!$stmt->execute()) {
            http_response_code(500);
            echo json_encode(['ok' => false, 'error' => $stmt->error]);
            exit;
        }
        $newId = $stmt->insert_id;
        $stmt->close();

        echo json_encode(['ok' => true, 'id' => $newId]);
        exit;
    }

    if ($action === 'accept_proposal') {
        $proposalId = (int)($input['proposalId'] ?? 0);
        if ($proposalId <= 0) {
            http_response_code(422);
            echo json_encode(['ok' => false, 'error' => 'Invalid proposal ID']);
            exit;
        }

        $stmt = $conn->prepare("SELECT project_id, freelancer_id, proposed_amount FROM proposals WHERE proposal_id = ?");
        $stmt->bind_param("i", $proposalId);
        $stmt->execute();
        $prop = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if (!$prop) {
            http_response_code(404);
            echo json_encode(['ok' => false, 'error' => 'Proposal not found']);
            exit;
        }

        $projectId    = (int)$prop['project_id'];
        $freelancerId = (int)$prop['freelancer_id'];
        $agreedAmount = (float)$prop['proposed_amount'];

        $conn->begin_transaction();
        try {
            $u1 = $conn->prepare("UPDATE proposals SET proposal_status = 'accepted' WHERE proposal_id = ?");
            $u1->bind_param("i", $proposalId);
            $u1->execute();
            $u1->close();

            $u2 = $conn->prepare("UPDATE proposals SET proposal_status = 'rejected' WHERE project_id = ? AND proposal_id <> ?");
            $u2->bind_param("ii", $projectId, $proposalId);
            $u2->execute();
            $u2->close();

            $ins = $conn->prepare("INSERT INTO assignments (project_id, freelancer_id, proposal_id, agreed_amount, assignment_status) VALUES (?, ?, ?, ?, 'active')");
            $ins->bind_param("iiid", $projectId, $freelancerId, $proposalId, $agreedAmount);
            $ins->execute();
            $assignmentId = $ins->insert_id;
            $ins->close();

            $conn->commit();
            echo json_encode(['ok' => true, 'assignmentId' => $assignmentId]);
        } catch (Throwable $e) {
            $conn->rollback();
            http_response_code(500);
            echo json_encode(['ok' => false, 'error' => $e->getMessage()]);
        }
        exit;
    }

    if ($action === 'complete_project') {
        $projectId = (int)($input['projectId'] ?? 0);
        if ($projectId <= 0) {
            http_response_code(422);
            echo json_encode(['ok' => false, 'error' => 'Invalid project ID']);
            exit;
        }

        $stmt = $conn->prepare("UPDATE projects SET project_status = 'completed' WHERE project_id = ?");
        $stmt->bind_param("i", $projectId);
        $stmt->execute();
        $stmt->close();

        echo json_encode(['ok' => true]);
        exit;
    }

    if ($action === 'record_payment') {
        $projectId = (int)($input['projectId'] ?? 0);
        $amount    = (float)($input['amount'] ?? 0);

        $stmt = $conn->prepare("SELECT assignment_id FROM assignments WHERE project_id = ? ORDER BY assignment_id DESC LIMIT 1");
        $stmt->bind_param("i", $projectId);
        $stmt->execute();
        $row = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if (!$row) {
            http_response_code(404);
            echo json_encode(['ok' => false, 'error' => 'Assignment not found for project']);
            exit;
        }

        $assignmentId = (int)$row['assignment_id'];
        $methodName   = 'escrow_release';
        $statusName   = 'completed';

        $call = $conn->prepare("CALL sp_record_payment(?, ?, ?, ?)");
        $call->bind_param("idss", $assignmentId, $amount, $methodName, $statusName);
        $call->execute();
        $call->close();
        while ($conn->more_results() && $conn->next_result()) {
            $conn->use_result();
        }

        echo json_encode(['ok' => true]);
        exit;
    }

    if ($action === 'submit_review') {
        $projectId  = (int)($input['projectId'] ?? 0);
        $reviewerId = (int)($input['reviewerId'] ?? 0);
        $rating     = (int)($input['rating'] ?? 5);
        $comment    = trim($input['comment'] ?? '');

        $stmt = $conn->prepare("SELECT assignment_id, freelancer_id FROM assignments WHERE project_id = ? ORDER BY assignment_id DESC LIMIT 1");
        $stmt->bind_param("i", $projectId);
        $stmt->execute();
        $row = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if (!$row) {
            http_response_code(404);
            echo json_encode(['ok' => false, 'error' => 'Assignment not found']);
            exit;
        }

        $assignmentId = (int)$row['assignment_id'];
        $revieweeId   = (int)$row['freelancer_id'];

        $ins = $conn->prepare("INSERT INTO reviews (assignment_id, reviewer_id, reviewee_id, rating, comment) VALUES (?, ?, ?, ?, ?)");
        $ins->bind_param("iiiis", $assignmentId, $reviewerId, $revieweeId, $rating, $comment);
        $ins->execute();
        $ins->close();

        echo json_encode(['ok' => true]);
        exit;
    }

    if ($action === 'add_skill') {
        $skillName = trim($input['skillName'] ?? '');
        if (strlen($skillName) < 2) {
            http_response_code(422);
            echo json_encode(['ok' => false, 'error' => 'Skill name too short']);
            exit;
        }

        $checkSkills = $conn->query("SHOW TABLES LIKE 'skills'");
        if ($checkSkills && $checkSkills->num_rows > 0) {
            $stmt = $conn->prepare("INSERT IGNORE INTO skills (skill_name) VALUES (?)");
            $stmt->bind_param("s", $skillName);
            $stmt->execute();
            $stmt->close();
        }

        echo json_encode(['ok' => true]);
        exit;
    }

    http_response_code(400);
    echo json_encode(['ok' => false, 'error' => 'Unsupported POST action']);
    exit;
}

http_response_code(405);
echo json_encode(['ok' => false, 'error' => 'Method not allowed']);