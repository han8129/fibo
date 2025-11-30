#lang racket/base

(provide fibonacci?
         fibonacci-n
         fibonacci-value)

(struct fibonacci (n value) #:transparent)

;; Pure naive fib – only used for small n or testing
(define (naive-fib n)
  (cond [(zero? n) 0]
        [(= n 1) 1]
        [else (+ (naive-fib (- n 1))
                 (naive-fib (- n 2)))]))

(provide naive-fib)
