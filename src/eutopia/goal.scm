;;; eutopia-goal — a goal that advances across rounds, recorded in its session.
;;;
;;; Written from docs/reference/goal.md. A goal is state inside one session: it has an id, a
;;; statement and a limit on rounds; each completed round is recorded in the session; and it
;;; ends in exactly three ways — met, cancelled, or exhausted.

(define-module (eutopia goal)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-9)
  #:use-module (ice-9 format)
  #:use-module (eutopia service)
  #:use-module (eutopia cordis)
  #:use-module (eutopia session)
  #:export (component-provides component-version
            goal-effect-body goal-service
            make-goal goal-id goal-statement goal-round-limit
            goal-record! goal-advance! goal-cancel!
            goal-status goal-rounds goal-session))

(define (field fields key)
  (let ((p (and (list? fields) (assq key (filter pair? fields)))))
    (and p (cadr p))))

(define-record-type <goal>
  (make-goal-record id statement round-limit rounds status session)
  goal?
  (id          goal-id)
  (statement   goal-statement)
  (round-limit goal-round-limit)
  (rounds      goal-rounds set-goal-rounds!)
  (status      goal-status set-goal-status!)
  (session     goal-session set-goal-session!))

(define* (make-goal . fields)
  "A goal: an id, a statement, and the limit on rounds."
  (make-goal-record (field fields 'id)
                    (field fields 'statement)
                    (or (field fields 'round-limit) 1)
                    '() 'active #f))

;; goal.md §The interface: "A round is recorded as a `note` entry."
(define (record-round! goal event content)
  (let ((session (goal-session goal)))
    (when session
      (session-append session
                      (session-entry (list 'kind 'note)
                                     (list 'content (cons (list 'goal (goal-id goal))
                                                          (cons (list 'event event) content)))
                                     (list 'producer 'agent))))))

;; session.md §Entries a component owns: a goal's current status is state the component owns,
;; not a statement about the conversation. It is recorded under the component's own namespace
;; so the record keeps it across a restart and the projection passes it over — the surface
;; reads the goal's state without the model ever seeing it.
(define (record-status! goal)
  (let ((session (goal-session goal)))
    (when session
      (session-append session
                      (session-entry (list 'kind 'plugin:goals/status)
                                     (list 'content (list (list 'goal (goal-id goal))
                                                          (list 'status (goal-status goal))
                                                          (list 'rounds (length (goal-rounds goal)))
                                                          (list 'round-limit (goal-round-limit goal))))
                                     (list 'producer 'agent))))))

(define (goal-record! goal session)
  "Put GOAL in SESSION's record. A goal with no session cannot advance: it is state, and
   state needs a record."
  (set-goal-session! goal session)
  (record-round! goal 'started
                 (list (list 'statement (goal-statement goal))
                       (list 'round-limit (goal-round-limit goal))))
  (record-status! goal)
  goal)

(define* (goal-advance! goal . fields)
  "Record one completed round. Its conclusion and reason enter the session's record; a round
   carrying `(met #t)` ends the goal as met, and the round that reaches the limit ends it as
   exhausted. An ended goal does not advance again."
  (unless (eq? (goal-status goal) 'active)
    (throw 'goal-ended (goal-id goal)))
  (unless (goal-session goal)
    (throw 'goal-no-session (goal-id goal)))
  (let* ((conclusion (field fields 'conclusion))
         (reason (field fields 'reason))
         (met (field fields 'met))
         (rounds (goal-rounds goal))
         (n (+ 1 (length rounds)))
         (round (list (list 'round n)
                      (list 'conclusion conclusion)
                      (list 'reason reason))))
    (set-goal-rounds! goal (append rounds (list round)))
    (record-round! goal 'advance
                   (list (list 'round n)
                         (list 'conclusion conclusion)
                         (list 'reason reason)))
    (cond
     (met (set-goal-status! goal 'met))
     ((>= n (goal-round-limit goal)) (set-goal-status! goal 'exhausted)))
    ;; after the status has moved, so the entry records where the goal stands now
    (record-status! goal)
    goal))

(define (goal-cancel! goal)
  "End the goal as cancelled. Its record stays in the session."
  (unless (eq? (goal-status goal) 'active)
    (throw 'goal-ended (goal-id goal)))
  (set-goal-status! goal 'cancelled)
  (record-round! goal 'cancelled
                 (list (list 'round (length (goal-rounds goal)))
                       (list 'conclusion #f)
                       (list 'reason "cancelled")))
  (record-status! goal)
  goal)

(define (component-provides) '(eutopia-goal))
(define (component-version) "0.1.0")

(define (goal-service)
  (list 'service
        (cons 'make make-goal)
        (cons 'record! goal-record!)
        (cons 'advance! goal-advance!)
        (cons 'cancel! goal-cancel!)
        (cons 'status goal-status)
        (cons 'rounds goal-rounds)))

(define (goal-effect-body ctx config)
  (ctx-provide ctx 'eutopia-goal (goal-service)))
