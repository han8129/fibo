#lang racket/base

(provide config)

(define config
  (hash 'port 8000
        'listen-ip "127.0.0.1"
        'db-path "fib-cache.db"))
