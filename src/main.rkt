#lang racket/base

(require "adapters/web-server.rkt"
         "interfaces/persistence/sqlite-cache.rkt"
         "../config/default.rkt")

(define cache-repo
  (make-sqlite-cache-repo #:database (hash-ref config 'db-path)))

(displayln "Starting Clean Fibonacci Server...")
(start-server cache-repo)
