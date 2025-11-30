;; fibo/src/interfaces/persistence/sqlite-cache.rkt
#lang racket/base

(require db
         racket/string
         "../cache-repository.rkt")   ;; ← uses the fixed one above

(provide make-sqlite-cache-repo)

(define (make-sqlite-cache-repo #:database db-path)
  (define dbc (sqlite3-connect #:database db-path #:mode 'read/write))

  (query-exec dbc
    "CREATE TABLE IF NOT EXISTS fib_cache (
       n   INTEGER PRIMARY KEY,
       val INTEGER NOT NULL
     )")

  (define memo (make-hash))

  ;; Warm in-memory cache
  (for ([(n val) (in-query dbc "SELECT n, val FROM fib_cache")])
    (hash-set! memo n val))

  (printf "SQLite cache warmed with ~a entries\n" (hash-count memo))

  ;; ← This now satisfies the contract 100%
  (make-cache-repo
   #:get   (λ (n) (hash-ref memo n #f))
   #:set!  (λ (n v)
             (hash-set! memo n v)
             (query-exec dbc
               "INSERT OR REPLACE INTO fib_cache (n, val) VALUES (?, ?)"
               n v))
   #:warm! (λ () (void))))
