;; fibo/src/interfaces/cache-repository.rkt
#lang racket/base

(require racket/contract)

(provide
 (contract-out
  [cache-repo? predicate/c]

  [make-cache-repo
   (->* (#:get  (-> exact-nonnegative-integer? (or/c #f exact-integer?))
         #:set! (-> exact-nonnegative-integer? exact-integer? void?))
        (#:warm! (-> any))
        cache-repo?)]

  [cache-get   (-> cache-repo? exact-nonnegative-integer? (or/c #f exact-integer?))]
  [cache-set!  (-> cache-repo? exact-nonnegative-integer? exact-integer? void?)]
  [cache-warm! (-> cache-repo? any)]))

(struct cache-repo (get set! warm!) #:transparent)

(define (cache-get   repo n) ((cache-repo-get   repo) n))
(define (cache-set!  repo n v) ((cache-repo-set!  repo) n v))
(define (cache-warm! repo)     ((cache-repo-warm! repo)))

(define (make-cache-repo #:get   get-proc
                         #:set!  set!-proc
                         #:warm! [warm!-proc void])
  (cache-repo get-proc set!-proc warm!-proc))
