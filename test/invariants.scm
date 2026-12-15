;;; eutopia-goal, as executable assertions.
;;;
;;; Every assertion is written from a clause of docs/reference/goal.md. The suite is written
;;; before the implementation exists: a failing test means the implementation departs from
;;; the contract, not that the test is wrong.

(use-modules (ice-9 optargs)
             (srfi srfi-1)
             (ice-9 format)
             (eutopia session)
             (eutopia goal))

(define passed 0)
(define failed 0)

(define (check name thunk)
  (let ((result (catch #t thunk (lambda (key . args) (cons 'error (cons key args))))))
    (cond ((eq? result #t)
           (set! passed (+ passed 1))
           (format #t "ok   ~a~%" name))
          (else
           (set! failed (+ failed 1))
           (format #t "FAIL ~a~%" name)
           (unless (eq? result #f)
             (format #t "     ~a~%" result))))))

(define-syntax check-that
  (syntax-rules ()
    ((_ name expr) (check name (lambda () expr)))))

(define (field alist key)
  (let ((p (and (list? alist) (assq key (filter pair? alist)))))
    (and p (cadr p))))

(define (fresh-session)
  (session-open (list 'id "goal-session")))

(define* (new-goal #:optional (limit 5))
  (make-goal (list 'id "coverage")
             (list 'statement "Raise coverage to 80%")
             (list 'round-limit limit)))

(define (note-entries session)
  (filter (lambda (e) (eq? (entry-kind-of e) 'note)) (session-entries session)))

;;; ---------------------------------------------------------------------------
;;; goal.md §The interface: "goal-record! goal session: puts the goal in a session's
;;; record; a goal with no session cannot advance"
;;; ---------------------------------------------------------------------------

(check-that "a goal recorded in a session can be advanced by a round"
  (let* ((s (fresh-session))
         (g (new-goal)))
    (goal-record! g s)
    (goal-advance! g (list 'conclusion "added tests") (list 'reason "coverage 68 to 74"))
    (and (eq? (goal-status g) 'active)
         (= 1 (length (goal-rounds g))))))

;;; ---------------------------------------------------------------------------
;;; goal.md §How it advances: "Each round records a conclusion and its reason."
;;; ---------------------------------------------------------------------------

(check-that "each round's conclusion and reason enter the session record"
  (let* ((s (fresh-session))
         (g (new-goal)))
    (goal-record! g s)
    (goal-advance! g (list 'conclusion "added tests") (list 'reason "coverage 68 to 74"))
    (let ((notes (note-entries s)))
      (and (pair? notes)
           (any (lambda (e)
                  (let ((c (entry-content-of e)))
                    (and (equal? (field c 'conclusion) "added tests")
                         (equal? (field c 'reason) "coverage 68 to 74"))))
                notes)))))

;;; ---------------------------------------------------------------------------
;;; goal.md §How it advances: "The goal is met, is cancelled, or reaches the round limit —
;;; those are the three ways a goal ends. There is no fourth."
;;; ---------------------------------------------------------------------------

(check-that "a round declaring the goal met ends it, and the record remains"
  (let* ((s (fresh-session))
         (g (new-goal)))
    (goal-record! g s)
    (goal-advance! g (list 'conclusion "coverage reached 80%")
                   (list 'reason "the target was the statement") (list 'met #t))
    (and (eq? (goal-status g) 'met)
         (pair? (note-entries s)))))

(check-that "cancelling a goal ends it, and the record remains"
  (let* ((s (fresh-session))
         (g (new-goal)))
    (goal-record! g s)
    (goal-advance! g (list 'conclusion "some progress") (list 'reason "still going"))
    (goal-cancel! g)
    (and (eq? (goal-status g) 'cancelled)
         (pair? (note-entries s)))))

(check-that "reaching the round limit ends the goal as exhausted"
  (let* ((s (fresh-session))
         (g (new-goal 2)))
    (goal-record! g s)
    (goal-advance! g (list 'conclusion "one") (list 'reason "first"))
    (goal-advance! g (list 'conclusion "two") (list 'reason "second"))
    (eq? (goal-status g) 'exhausted)))

;;; ---------------------------------------------------------------------------
;;; goal.md §Preconditions: "A session is unread | The goal cannot be advanced: it is
;;; state, and state needs a session"
;;; ---------------------------------------------------------------------------

(check-that "a goal with no session cannot be advanced"
  (let ((g (new-goal)))
    (eq? (catch 'goal-no-session
            (lambda ()
              (goal-advance! g (list 'conclusion "x") (list 'reason "y"))
              #f)
            (lambda (key . args) #t))
         #t)))

;;; ---------------------------------------------------------------------------
;;; goal.md §The interface: "An ended goal does not advance again."
;;; ---------------------------------------------------------------------------

(check-that "an ended goal does not advance again"
  (let* ((s (fresh-session))
         (g (new-goal)))
    (goal-record! g s)
    (goal-cancel! g)
    (and (eq? (goal-status g) 'cancelled)
         (eq? (catch 'goal-ended
                (lambda ()
                  (goal-advance! g (list 'conclusion "x") (list 'reason "y"))
                  #f)
                (lambda (key . args) #t))
              #t))))

(format #t "~%~a passed, ~a failed~%" passed failed)
(exit (if (zero? failed) 0 1))
