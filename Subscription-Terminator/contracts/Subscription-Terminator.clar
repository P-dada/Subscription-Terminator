;; Subscription Terminator - Automatic subscription management
;; A smart contract for managing recurring subscriptions with cancellation and transfer features

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-cancelled (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-subscription-expired (err u105))
(define-constant err-payment-failed (err u106))

;; Data Variables
(define-data-var subscription-id-nonce uint u0)

;; Data Maps
(define-map subscriptions
  { subscription-id: uint }
  {
    subscriber: principal,
    service-provider: principal,
    amount: uint,
    interval: uint,
    next-payment: uint,
    is-active: bool,
    created-at: uint,
    cancelled-at: (optional uint)
  }
)

(define-map user-subscriptions
  { user: principal, index: uint }
  { subscription-id: uint }
)

(define-map user-subscription-count
  { user: principal }
  { count: uint }
)

;; Private Functions
(define-private (get-next-subscription-id)
  (let ((current-id (var-get subscription-id-nonce)))
    (var-set subscription-id-nonce (+ current-id u1))
    current-id
  )
)

;; Read-Only Functions
(define-read-only (get-subscription (subscription-id uint))
  (map-get? subscriptions { subscription-id: subscription-id })
)

(define-read-only (get-user-subscription-count (user principal))
  (default-to { count: u0 } (map-get? user-subscription-count { user: user }))
)

(define-read-only (get-user-subscription-id (user principal) (index uint))
  (map-get? user-subscriptions { user: user, index: index })
)

(define-read-only (is-subscription-active (subscription-id uint))
  (match (get-subscription subscription-id)
    subscription (get is-active subscription)
    false
  )
)

(define-read-only (is-payment-due (subscription-id uint))
  (match (get-subscription subscription-id)
    subscription 
      (and 
        (get is-active subscription)
        (<= (get next-payment subscription) stacks-block-height)
      )
    false
  )
)

;; Public Functions

;; Create a new subscription
(define-public (create-subscription 
  (service-provider principal)
  (amount uint)
  (interval uint))
  (let
    (
      (subscription-id (get-next-subscription-id))
      (subscriber tx-sender)
      (user-count (get count (get-user-subscription-count subscriber)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> interval u0) err-invalid-amount)
    
    ;; Create subscription record
    (map-set subscriptions
      { subscription-id: subscription-id }
      {
        subscriber: subscriber,
        service-provider: service-provider,
        amount: amount,
        interval: interval,
        next-payment: (+ stacks-block-height interval),
        is-active: true,
        created-at: stacks-block-height,
        cancelled-at: none
      }
    )
    
    ;; Add to user's subscription list
    (map-set user-subscriptions
      { user: subscriber, index: user-count }
      { subscription-id: subscription-id }
    )
    
    ;; Update user subscription count
    (map-set user-subscription-count
      { user: subscriber }
      { count: (+ user-count u1) }
    )
    
    (ok subscription-id)
  )
)

;; Cancel a subscription
(define-public (cancel-subscription (subscription-id uint))
  (let
    (
      (subscription (unwrap! (get-subscription subscription-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
    (asserts! (get is-active subscription) err-already-cancelled)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription {
        is-active: false,
        cancelled-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

;; Transfer subscription to another user
(define-public (transfer-subscription 
  (subscription-id uint)
  (new-subscriber principal))
  (let
    (
      (subscription (unwrap! (get-subscription subscription-id) err-not-found))
      (new-user-count (get count (get-user-subscription-count new-subscriber)))
    )
    (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
    (asserts! (get is-active subscription) err-already-cancelled)
    
    ;; Update subscription with new subscriber
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription { subscriber: new-subscriber })
    )
    
    ;; Add to new user's subscription list
    (map-set user-subscriptions
      { user: new-subscriber, index: new-user-count }
      { subscription-id: subscription-id }
    )
    
    ;; Update new user subscription count
    (map-set user-subscription-count
      { user: new-subscriber }
      { count: (+ new-user-count u1) }
    )
    
    (ok true)
  )
)

;; Process payment for a subscription
(define-public (process-payment (subscription-id uint))
  (let
    (
      (subscription (unwrap! (get-subscription subscription-id) err-not-found))
    )
    (asserts! (get is-active subscription) err-already-cancelled)
    (asserts! (<= (get next-payment subscription) stacks-block-height) err-payment-failed)
    
    ;; Transfer payment from subscriber to service provider
    (try! (stx-transfer? 
      (get amount subscription)
      (get subscriber subscription)
      (get service-provider subscription)
    ))
    
    ;; Update next payment block
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription {
        next-payment: (+ stacks-block-height (get interval subscription))
      })
    )
    
    (ok true)
  )
)

;; Auto-terminate subscription if payment fails (can be called by anyone)
(define-public (auto-terminate-if-expired (subscription-id uint) (grace-period uint))
  (let
    (
      (subscription (unwrap! (get-subscription subscription-id) err-not-found))
      (payment-deadline (+ (get next-payment subscription) grace-period))
    )
    (asserts! (get is-active subscription) err-already-cancelled)
    (asserts! (> stacks-block-height payment-deadline) err-subscription-expired)
    
    ;; Auto-cancel the subscription
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription {
        is-active: false,
        cancelled-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

;; Update subscription amount (only by subscriber)
(define-public (update-subscription-amount 
  (subscription-id uint)
  (new-amount uint))
  (let
    (
      (subscription (unwrap! (get-subscription subscription-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
    (asserts! (get is-active subscription) err-already-cancelled)
    (asserts! (> new-amount u0) err-invalid-amount)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription { amount: new-amount })
    )
    
    (ok true)
  )
)

;; Reactivate a cancelled subscription
(define-public (reactivate-subscription (subscription-id uint))
  (let
    (
      (subscription (unwrap! (get-subscription subscription-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
    (asserts! (not (get is-active subscription)) err-invalid-amount)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription {
        is-active: true,
        next-payment: (+ stacks-block-height (get interval subscription)),
        cancelled-at: none
      })
    )
    
    (ok true)
  )
)