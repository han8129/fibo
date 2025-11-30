#lang racket/base

(require web-server/servlet
         web-server/servlet-env
         racket/string
         "../interfaces/web-controller.rkt"
         "../../config/default.rkt")

(provide start-server)

(define (start-server cache-repo)
  (define cfg config)
  (serve/servlet
   (λ (req)
     (define uri-str (url->string (request-uri req)))
     (displayln (format "→ ~a" uri-str))
     (cond
       [(equal? uri-str "/")                (root-handler req)]
       [(string-prefix? uri-str "/fib")     (fib-handler req cache-repo)]
       [(string-prefix? uri-str "/status/") (status-handler req)]
       [else (response/xexpr #:code 404 '(h1 "404"))]))
   #:port (hash-ref cfg 'port)
   #:listen-ip (hash-ref cfg 'listen-ip)
   #:servlet-regexp #px"^.*$"
   #:launch-browser? #f
   #:extra-files-paths (list (build-path (current-directory) "static"))))
