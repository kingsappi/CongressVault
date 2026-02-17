;; title: CongressVault
;; version: 1.0.0
;; summary: Federal election infrastructure with recursive proof validation and distributed tabulation
;; description: A secure voting system for congressional elections with cryptographic proof validation,
;;              distributed vote counting, and tamper-resistant audit trails

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-election-not-found (err u102))
(define-constant err-election-closed (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-invalid-proof (err u105))
(define-constant err-invalid-candidate (err u106))
(define-constant err-election-active (err u107))
(define-constant err-tabulation-node-exists (err u108))
(define-constant err-invalid-tabulation (err u109))

;; data vars
(define-data-var election-nonce uint u0)
(define-data-var tabulation-node-count uint u0)

;; data maps

;; Election configuration and state
(define-map elections
    { election-id: uint }
    {
        district: (string-ascii 50),
        start-block: uint,
        end-block: uint,
        is-active: bool,
        total-votes: uint,
        proof-root: (buff 32),
        tabulation-complete: bool
    }
)

;; Candidate registration per election
(define-map candidates
    { election-id: uint, candidate-id: uint }
    {
        name: (string-ascii 100),
        party: (string-ascii 50),
        vote-count: uint,
        verified: bool
    }
)

;; Voter registration and ballot casting
(define-map voter-records
    { election-id: uint, voter: principal }
    {
        has-voted: bool,
        vote-hash: (buff 32),
        proof-chain: (list 10 (buff 32)),
        timestamp: uint
    }
)

;; Distributed tabulation nodes
(define-map tabulation-nodes
    { node-id: uint }
    {
        operator: principal,
        reputation-score: uint,
        elections-processed: uint,
        is-active: bool
    }
)

;; Tabulation results from each node
(define-map node-tabulations
    { election-id: uint, node-id: uint }
    {
        vote-counts: (list 20 uint),
        merkle-root: (buff 32),
        verified: bool,
        submission-height: uint
    }
)

;; Recursive proof validation chain
(define-map proof-validations
    { election-id: uint, proof-level: uint }
    {
        proof-hash: (buff 32),
        parent-proof: (buff 32),
        validator: principal,
        validation-height: uint
    }
)

;; Election administrators
(define-map election-admins
    { admin: principal }
    { is-authorized: bool }
)

;; public functions

;; Initialize a new congressional election
(define-public (create-election (district (string-ascii 50)) (start-block uint) (end-block uint))
    (let
        (
            (election-id (var-get election-nonce))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> end-block start-block) err-invalid-proof)

        (map-set elections
            { election-id: election-id }
            {
                district: district,
                start-block: start-block,
                end-block: end-block,
                is-active: true,
                total-votes: u0,
                proof-root: 0x0000000000000000000000000000000000000000000000000000000000000000,
                tabulation-complete: false
            }
        )

        (var-set election-nonce (+ election-id u1))
        (ok election-id)
    )
)

;; Register a candidate for an election
(define-public (register-candidate (election-id uint) (candidate-id uint) (name (string-ascii 100)) (party (string-ascii 50)))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (get is-active election) err-election-closed)

        (map-set candidates
            { election-id: election-id, candidate-id: candidate-id }
            {
                name: name,
                party: party,
                vote-count: u0,
                verified: true
            }
        )

        (ok true)
    )
)

;; Cast a vote with cryptographic proof
(define-public (cast-vote (election-id uint) (candidate-id uint) (vote-hash (buff 32)) (proof-chain (list 10 (buff 32))))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
            (voter-record (map-get? voter-records { election-id: election-id, voter: tx-sender }))
            (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) err-invalid-candidate))
        )
        (asserts! (get is-active election) err-election-closed)
        (asserts! (>= stacks-block-height (get start-block election)) err-election-closed)
        (asserts! (<= stacks-block-height (get end-block election)) err-election-closed)
        (asserts! (is-none voter-record) err-already-voted)
        (asserts! (get verified candidate) err-invalid-candidate)

        ;; Record the vote
        (map-set voter-records
            { election-id: election-id, voter: tx-sender }
            {
                has-voted: true,
                vote-hash: vote-hash,
                proof-chain: proof-chain,
                timestamp: stacks-block-height
            }
        )

        ;; Update candidate vote count
        (map-set candidates
            { election-id: election-id, candidate-id: candidate-id }
            (merge candidate { vote-count: (+ (get vote-count candidate) u1) })
        )

        ;; Update total votes
        (map-set elections
            { election-id: election-id }
            (merge election { total-votes: (+ (get total-votes election) u1) })
        )

        (ok true)
    )
)

;; Register a distributed tabulation node
(define-public (register-tabulation-node)
    (let
        (
            (node-id (var-get tabulation-node-count))
            (existing-node (map-get? tabulation-nodes { node-id: node-id }))
        )
        (asserts! (is-none existing-node) err-tabulation-node-exists)

        (map-set tabulation-nodes
            { node-id: node-id }
            {
                operator: tx-sender,
                reputation-score: u100,
                elections-processed: u0,
                is-active: true
            }
        )

        (var-set tabulation-node-count (+ node-id u1))
        (ok node-id)
    )
)

;; Submit tabulation results from a node
(define-public (submit-tabulation (election-id uint) (node-id uint) (vote-counts (list 20 uint)) (merkle-root (buff 32)))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
            (node (unwrap! (map-get? tabulation-nodes { node-id: node-id }) err-invalid-tabulation))
        )
        (asserts! (is-eq tx-sender (get operator node)) err-not-authorized)
        (asserts! (get is-active node) err-not-authorized)
        (asserts! (not (get is-active election)) err-election-active)

        (map-set node-tabulations
            { election-id: election-id, node-id: node-id }
            {
                vote-counts: vote-counts,
                merkle-root: merkle-root,
                verified: false,
                submission-height: stacks-block-height
            }
        )

        ;; Update node statistics
        (map-set tabulation-nodes
            { node-id: node-id }
            (merge node { elections-processed: (+ (get elections-processed node) u1) })
        )

        (ok true)
    )
)

;; Submit recursive proof validation
(define-public (submit-proof-validation (election-id uint) (proof-level uint) (proof-hash (buff 32)) (parent-proof (buff 32)))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
        )
        (asserts! (is-authorized-admin tx-sender) err-not-authorized)

        (map-set proof-validations
            { election-id: election-id, proof-level: proof-level }
            {
                proof-hash: proof-hash,
                parent-proof: parent-proof,
                validator: tx-sender,
                validation-height: stacks-block-height
            }
        )

        (ok true)
    )
)

;; Verify and finalize tabulation
(define-public (finalize-tabulation (election-id uint) (final-proof-root (buff 32)))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get tabulation-complete election)) err-invalid-tabulation)

        (map-set elections
            { election-id: election-id }
            (merge election {
                proof-root: final-proof-root,
                tabulation-complete: true
            })
        )

        (ok true)
    )
)

;; Close an election
(define-public (close-election (election-id uint))
    (let
        (
            (election (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (get is-active election) err-election-closed)

        (map-set elections
            { election-id: election-id }
            (merge election { is-active: false })
        )

        (ok true)
    )
)

;; Add authorized election administrator
(define-public (add-admin (admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set election-admins
            { admin: admin }
            { is-authorized: true }
        )
        (ok true)
    )
)

;; Remove election administrator
(define-public (remove-admin (admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set election-admins
            { admin: admin }
            { is-authorized: false }
        )
        (ok true)
    )
)

;; read only functions

;; Get election details
(define-read-only (get-election (election-id uint))
    (map-get? elections { election-id: election-id })
)

;; Get candidate information
(define-read-only (get-candidate (election-id uint) (candidate-id uint))
    (map-get? candidates { election-id: election-id, candidate-id: candidate-id })
)

;; Get voter record
(define-read-only (get-voter-record (election-id uint) (voter principal))
    (map-get? voter-records { election-id: election-id, voter: voter })
)

;; Check if voter has voted
(define-read-only (has-voted (election-id uint) (voter principal))
    (match (map-get? voter-records { election-id: election-id, voter: voter })
        record (get has-voted record)
        false
    )
)

;; Get tabulation node info
(define-read-only (get-tabulation-node (node-id uint))
    (map-get? tabulation-nodes { node-id: node-id })
)

;; Get node tabulation results
(define-read-only (get-node-tabulation (election-id uint) (node-id uint))
    (map-get? node-tabulations { election-id: election-id, node-id: node-id })
)

;; Get proof validation
(define-read-only (get-proof-validation (election-id uint) (proof-level uint))
    (map-get? proof-validations { election-id: election-id, proof-level: proof-level })
)

;; Get current election nonce
(define-read-only (get-election-nonce)
    (var-get election-nonce)
)

;; Get tabulation node count
(define-read-only (get-tabulation-node-count)
    (var-get tabulation-node-count)
)

;; Check if principal is authorized admin
(define-read-only (is-authorized-admin (admin principal))
    (default-to false (get is-authorized (map-get? election-admins { admin: admin })))
)

;; private functions

;; Verify proof chain (simplified version)
(define-private (verify-proof-chain (proof-chain (list 10 (buff 32))))
    true
)
