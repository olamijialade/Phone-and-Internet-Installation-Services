;; Phone and Internet Installation Services - Technicians Contract
;; Manages technician dispatch and scheduling

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-TECHNICIAN-NOT-FOUND (err u201))
(define-constant ERR-INVALID-SKILL (err u202))
(define-constant ERR-ALREADY-ASSIGNED (err u203))
(define-constant ERR-NOT-AVAILABLE (err u204))

;; Data Variables
(define-data-var next-technician-id uint u1)

;; Data Maps
(define-map technicians
  { technician-id: uint }
  {
    name: (string-ascii 100),
    phone: (string-ascii 20),
    email: (string-ascii 100),
    skills: (list 10 (string-ascii 50)),
    certification-level: (string-ascii 20),
    active: bool,
    hire-date: uint,
    total-jobs: uint,
    average-rating: uint
  }
)

(define-map technician-availability
  { technician-id: uint, date: uint }
  {
    available: bool,
    start-time: (string-ascii 10),
    end-time: (string-ascii 10),
    max-appointments: uint,
    current-appointments: uint
  }
)

(define-map technician-assignments
  { assignment-id: uint }
  {
    technician-id: uint,
    appointment-id: uint,
    assigned-date: uint,
    status: (string-ascii 20),
    completion-time: (optional uint),
    customer-rating: (optional uint)
  }
)

;; Read-only functions
(define-read-only (get-technician (technician-id uint))
  (map-get? technicians { technician-id: technician-id })
)

(define-read-only (get-technician-availability (technician-id uint) (date uint))
  (map-get? technician-availability { technician-id: technician-id, date: date })
)

(define-read-only (get-assignment (assignment-id uint))
  (map-get? technician-assignments { assignment-id: assignment-id })
)

(define-read-only (is-technician-available (technician-id uint) (date uint))
  (match (get-technician-availability technician-id date)
    availability (and
                  (get available availability)
                  (< (get current-appointments availability) (get max-appointments availability)))
    false
  )
)

;; Public functions
(define-public (register-technician
  (name (string-ascii 100))
  (phone (string-ascii 20))
  (email (string-ascii 100))
  (skills (list 10 (string-ascii 50)))
  (certification-level (string-ascii 20))
)
  (let
    (
      (technician-id (var-get next-technician-id))
    )
    ;; Only contract owner can register technicians
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set technicians
      { technician-id: technician-id }
      {
        name: name,
        phone: phone,
        email: email,
        skills: skills,
        certification-level: certification-level,
        active: true,
        hire-date: block-height,
        total-jobs: u0,
        average-rating: u0
      }
    )

    ;; Increment technician ID
    (var-set next-technician-id (+ technician-id u1))

    (ok technician-id)
  )
)

(define-public (set-availability
  (technician-id uint)
  (date uint)
  (available bool)
  (start-time (string-ascii 10))
  (end-time (string-ascii 10))
  (max-appointments uint)
)
  (begin
    ;; Only contract owner can set availability
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    ;; Validate technician exists
    (asserts! (is-some (get-technician technician-id)) ERR-TECHNICIAN-NOT-FOUND)

    (map-set technician-availability
      { technician-id: technician-id, date: date }
      {
        available: available,
        start-time: start-time,
        end-time: end-time,
        max-appointments: max-appointments,
        current-appointments: u0
      }
    )

    (ok true)
  )
)

(define-public (assign-technician
  (technician-id uint)
  (appointment-id uint)
)
  (let
    (
      (assignment-id (+ (* technician-id u1000) appointment-id))
    )
    ;; Only contract owner can assign technicians
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    ;; Validate technician exists and is active
    (let
      (
        (technician (unwrap! (get-technician technician-id) ERR-TECHNICIAN-NOT-FOUND))
      )
      (asserts! (get active technician) ERR-NOT-AVAILABLE)
    )

    (map-set technician-assignments
      { assignment-id: assignment-id }
      {
        technician-id: technician-id,
        appointment-id: appointment-id,
        assigned-date: block-height,
        status: "assigned",
        completion-time: none,
        customer-rating: none
      }
    )

    (ok assignment-id)
  )
)

;; Initialize sample technicians
(map-set technicians
  { technician-id: u1 }
  {
    name: "John Smith",
    phone: "555-0101",
    email: "john@techcorp.com",
    skills: (list "internet-install" "cable-modem" "wifi-setup"),
    certification-level: "senior",
    active: true,
    hire-date: block-height,
    total-jobs: u0,
    average-rating: u0
  }
)
