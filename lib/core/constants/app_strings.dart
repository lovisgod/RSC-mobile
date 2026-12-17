abstract final class AppStrings {
  // ─── Bottom nav tab labels ────────────────────────────────────────────────
  static const String tabHome = 'Home';
  static const String tabOrders = 'Orders';
  static const String tabMyItems = 'My Items';
  static const String tabCart = 'Cart';
  static const String tabProfile = 'Profile';

  // ─── App drawer ───────────────────────────────────────────────────────────
  static const String guestGreeting = 'Guest';
  static const String drawerSignInPrompt = 'Sign in to view your profile';
  static const String settings = 'Settings';

  // ─── Auth — branding ─────────────────────────────────────────────────────
  static const String appName = 'DineOut NG';
  static const String loginSubtitle =
      'Welcome back! Please log in to order delicious meals.';
  static const String registerSubtitle =
      'Create an account to discover restaurants around you.';

  // ─── Auth — field labels (uppercase, shown above inputs) ─────────────────
  static const String labelEmailOrPhone = 'EMAIL OR PHONE';
  static const String labelPassword = 'PASSWORD';
  static const String labelFullName = 'FULL NAME';
  static const String labelEmail = 'EMAIL';
  static const String labelPhone = 'PHONE NUMBER';
  static const String labelConfirmPassword = 'CONFIRM PASSWORD';

  // ─── Auth — field hints ───────────────────────────────────────────────────
  static const String hintEmailOrPhone = 'Enter email or phone number';
  static const String hintPassword = 'Enter your password';
  static const String hintFullName = 'Enter your full name';
  static const String hintEmail = 'Enter your email address';
  static const String hintPhone = 'Enter your phone number';
  static const String hintConfirmPassword = 'Confirm your password';

  // ─── Auth — buttons & links ───────────────────────────────────────────────
  static const String btnLogin = 'Log In';
  static const String btnRegister = 'Register';
  static const String loginFooterText = "Don't have an account?";
  static const String registerFooterText = 'Already have an account?';

  // ─── OTP verification screen ──────────────────────────────────────────────
  static const String otpTitle = 'Verify Your Account';
  static const String otpSubtitle =
      'Enter the 6-digit verification code sent to your phone and email.';
  static const String otpCodeExpiresIn = 'Code expires in ';
  static const String otpCodeExpired = 'Code expired';
  static const String btnVerify = 'Verify';
  static const String btnResendCode = 'Resend Code';
  static const String otpVerifySuccessMsg = 'Account verified! Please log in.';
  static const String snackVerifyingOtp = 'Verifying code...';
  static const String snackResendingOtp = 'Resending code...';
  static const String snackOtpResent = 'A new code has been sent.';
  static const String newCodeSentTo = 'New code sent to your ';

  // ─── Snackbar messages ────────────────────────────────────────────────────
  static const String snackLoggingIn = 'Logging in...';
  static const String snackCreatingAccount = 'Creating your account...';
  static const String snackSendingOtp = 'Sending verification code...';

  // ─── Home screen ──────────────────────────────────────────────────────────
  static const String deliveringTo = 'DELIVERING TO';
  static const String deliveryAddress = 'Lagos, Nigeria';
  static const String addDeliveryAddress = 'Add a delivery address';
  static const String ourOutlets = 'OUR OUTLETS';
  static const String viewAll = 'View All ›';
  static const String dailySpecials = 'DAILY SPECIALS';
  static const String todaysPick = "TODAY'S PICK";
  static const String exclusiveDiscounts = 'EXCLUSIVE DISCOUNTS';
  static const String promoDetailsTitle = 'Promo Details';
  static const String promoCode = 'PROMO CODE';
  static const String promoCodeCopied = 'Promo code copied';
  static const String validUntilPrefix = 'Valid until ';
  static const String validFromPrefix = 'Valid from ';
  static const String validAtAllOutlets = 'Valid at all outlets';
  static const String validAtOutletPrefix = 'Valid at ';
  static const String promoExpired = 'This promo has ended';
  static const String useCode = 'Use code: ';
  static const String orderNow = 'Order';
  static const String popular = 'Popular';
  static const String open = 'Open';
  static const String closed = 'Closed';
  static const String noOutletsAvailable = 'No outlets available';
  static const String noOutletsAvailableDescription =
      'There are currently no food kitchens available in your area. Please check again later.';
  static const String noDailySpecialsAvailable = 'No daily specials right now';
  static const String noDailySpecialsAvailableDescription =
      "Check back later for today's discounted picks.";
  static const String noExclusiveDiscountsAvailable = 'No discounts right now';
  static const String noExclusiveDiscountsAvailableDescription =
      'Check back soon for exclusive deals from your favorite outlets.';
  static const String multiOrderBannerStep1 = 'Pick outlets';
  static const String multiOrderBannerStep2 = 'Build one cart';
  static const String multiOrderBannerStep3 = 'Pay & track live';
  static const String noFavoritesYet = 'No favorites yet';
  static const String noFavoritesYetDescription =
      'Tap the heart on any menu item to save it here for quick reordering.';
  static const String noMenuItems = 'No items in this category';
  static const String menuCategoryLabel = 'MENU CATEGORY';
  static const String categoryUnavailable =
      'This category is currently unavailable.';
  static const String errorLoadingOutlets = 'Failed to load restaurants';
  static const String retry = 'Retry';

  // ─── Cart & item detail ───────────────────────────────────────────────────
  static const String unifiedCart = 'Unified Cart';
  static const String addToUnifiedCart = 'Add to Unified Cart';
  static const String proceedToCheckout = 'Proceed to Checkout →';
  static const String itemAddedToCart = 'added to cart';
  static const String yourCartIsEmpty = 'Your cart is empty';
  static const String cartEmptySubtitle =
      'Discover menus from popular outlets and customize your order.';
  static const String browseOutlets = 'Browse Outlets';
  static const String browseRestaurants = 'Browse Restaurants';
  static const String subtotal = 'Subtotal';
  static const String vatLabel = 'VAT (7.5%)';
  static const String estimatedTotal = 'Estimated Total';
  static const String required = 'Required';
  static const String optional = 'Optional';
  static const String addExtras = 'Add Extras';
  static const String items = 'items';

  // ─── Order History ────────────────────────────────────────────────────────
  static const String signInToSeeOrders = 'Sign in to see your orders';
  static const String signInToSeeOrdersSubtitle =
      'Your active and past orders will show up here';
  static const String signIn = 'Sign In';
  static const String seeAllOrders = 'See All →';
  static const String orderDetails = 'Order Details';
  static const String orderIdLabel = 'ORDER ID';
  static const String deliveredAndComplete = 'Delivered & Complete ✅';
  static const String reorderEntireOrder = 'Re-order this entire order 🔄';
  static const String itemsOrdered = 'ITEMS ORDERED';
  static const String ordersSubtitle =
      'Track active deliveries or browse your order history.';
  static const String ordersActive = 'Active';
  static const String ordersCompleted = 'Completed';
  static const String ordersCancelled = 'Cancelled';
  static const String noActiveOrdersYet = 'No active orders';
  static const String noCompletedOrders = 'No completed orders yet';
  static const String noCancelledOrders = 'No cancelled orders';
  static const String orderPrefix = 'Order';
  static const String makePayment = 'Make payment';
  static const String refund = 'Refund';
  static const String refundAmountLabel = 'Refund amount:';
  static const String deliveryCodeLabel = 'Delivery code:';
  static const String deliveryMode = 'Delivery';
  static const String takeoutMode = 'Takeout';
  static const String noOrdersYet = 'No orders yet';
  static const String startOrdering = 'Start ordering from Dineout NG Kitchens';
  static const String reorder = 'Reorder';
  static const String trackOrder = 'Track';
  static const String trackOrderCta = 'Track Order 🛵';
  static const String itemsAddedToCart =
      '✓ Items added to cart. Review and proceed to checkout!';
  static const String reorderFailed = 'Could not re-order. Please try again.';
  static const String trackOrderFailed =
      'Could not load this order. Please try again.';
  static const String deliveryModeLabel = 'DELIVERY';
  static const String takeoutModeLabel = 'TAKEOUT';
  static const String moreItemSuffix = 'more item';
  static const String moreItemsSuffix = 'more items';
  static const String subOrderSuffix = ' Sub-Order';
  static const String kitchenFallbackName = 'Kitchen';
  static const String itemFallbackName = 'Item';
  static const String reorderBanner =
      '🔄 Reorder from previous order. Review and update if needed.';

  // ─── Track ────────────────────────────────────────────────────────────────
  static const String orderProgress = 'Order Progress';
  static const String noActiveOrders = 'No active orders to track';
  static const String browseKitchensToOrder =
      'Browse kitchens to place a food order.';
  static const String noOrderId = '#NO-ORDER';
  static const String trackingComingSoon = 'Full order tracking coming soon';
  static const String estimatedDeliveryTime = 'ESTIMATED DELIVERY TIME';
  static const String etaProcessing = 'Processing...';
  static const String almostReady = 'Almost Ready...';
  static const String etaReady = 'Ready! 🎉';
  static const String etaOnTheWay = 'On the way! 🛵';
  static const String etaDelivered = 'Delivered! 🎉';
  static const String waitingForKitchen = 'Waiting for kitchen confirmation';
  static const String orderConfirmedByKitchen = 'Order processing please wait';
  static const String someItemsBeingFinished =
      'Some items are being finished up';
  static const String kitchenIsPreparingMeals =
      'Kitchen is preparing your meals';
  static const String orderReady = 'Your order is ready for pickup';
  static const String orderReadyForRider =
      'Your order is ready and waiting for a rider';
  static const String riderOnTheWay = 'Your rider is heading to you';
  static const String enjoyYourMeal = 'Enjoy your meal!';
  static const String orderCancelled = 'Order Cancelled';
  static const String orderCancelledSubtitle = 'This order has been cancelled';
  static const String orderTimeline = 'ORDER TIMELINE';
  static const String viewDetails = 'View Details';
  static const String live = 'Live';
  static const String reconnecting = 'Reconnecting...';
  static const String trackYourOrders = 'Track Your Orders';
  static const String signInToTrackSubtitle =
      'Sign in to track your active deliveries in real time';
  static const String signInToTrack = 'Sign In to Track';
  static const String kitchenBreakdowns = 'KITCHEN BREAKDOWNS';
  static const String receiptStatus = 'STATUS';
  static const String receiptFulfillment = 'FULFILLMENT';
  static const String receiptTotal = 'ORDER TOTAL';
  static const String receiptDelivery = 'Delivery';
  static const String receiptTakeout = 'Takeout';
  static const String paymentSummary = 'PAYMENT SUMMARY';
  static const String serviceCharge = 'Service charge';
  static const String discountLabel = 'Discount';
  static const String receiptPreparationTime = 'Estimated preparation time';
  static const String deliveryHandoffCode = 'DELIVERY HANDOFF CODE';
  static const String deliveryCodeCopied = 'Delivery code copied';
  static const String shareDeliveryCode =
      'Share this code with the rider upon receiving the delivery.';
  static const String riderActiveStatusPrefix = 'Active Status: ';
  static const String riderStatusAssigned = 'ASSIGNED';
  static const String riderStatusPickedUp = 'PICKED UP';
  static const String riderStatusDelivered = 'DELIVERED';
  static const String otherTrackedOrders = 'OTHER TRACKED ORDERS';

  // ─── Search ───────────────────────────────────────────────────────────────
  static const String searchAcrossAllOutlets = 'Search across all outlets...';
  static const String searchYourFavouriteMeal =
      'Search for your favourite meal';
  static const String noResultsFor = 'No results for';
  static const String trySearchingBy =
      'Try searching by meal name, cuisine, or restaurant';
  static const String viewOptions = 'View options';
  static const String itemPrepInstructionTitle = 'Preparation instruction';
  static const String itemPrepInstructionSubtitle =
      'Add item-specific notes like extra spicy, no onions, or sauce on the side.';
  static const String itemPrepInstructionHint = 'e.g. Extra spicy, no onions';
  static const String cartItemNotePrefix = 'Note: ';
  static const String updateCart = 'Update Cart';
  static const String inCart = 'In cart';
  static const String updatedInCart = 'updated in cart';

  // ─── Profile ──────────────────────────────────────────────────────────────
  static const String editProfile = 'Edit Profile';
  static const String defaultDeliveryAddress = 'DEFAULT DELIVERY ADDRESS';
  static const String setDefault = 'Set Default';
  static const String orderHistory = 'Order History';
  static const String noOrderHistory = 'You haven\'t placed any orders yet.';
  static const String loginToViewOrders = 'Log in to view your orders';
  static const String logOut = 'Log Out';
  static const String logOutConfirmTitle = 'Log Out';
  static const String logOutConfirmMessage =
      'Are you sure you want to log out?';
  static const String cancel = 'Cancel';
  static const String clearAll = 'Clear All';
  static const String clearCart = 'Clear Cart';
  static const String clearCartMessage =
      'Are you sure you want to remove all items from your cart?';
  static const String cartCleared = 'Cart cleared';
  static const String comingSoon = 'Coming soon';

  // ─── Edit profile ─────────────────────────────────────────────────────────
  static const String saveChanges = 'Save Changes';
  static const String profileUpdated = '✓ Profile updated successfully';
  static const String takePhoto = '📷 Take Photo';
  static const String chooseFromGallery = '🖼️ Choose from Gallery';
  static const String profilePhotoUpdated = '✓ Profile photo updated';
  static const String uploadingPhoto = 'Uploading photo...';
  static const String verifyChange = 'Verify Change';
  static const String verifyYourChange = 'Verify Your Change';
  static const String verifyChangeSubtitle =
      'Enter the 6-digit code sent to your phone and email to confirm the update.';
  static const String goBackToResendCode =
      'Go back and save your changes again to resend the code.';
  static const String didntReceiveCode = "Didn't receive a code?";
  static const String resend = 'Resend';

  // ─── Delivery addresses ───────────────────────────────────────────────────
  static const String deliveryAddresses = 'Delivery Addresses';
  static const String manageAddresses = 'Manage Addresses →';
  static const String addAddress = 'Add Address';
  static const String editAddress = 'Edit Address';
  static const String deleteAddress = 'Delete Address';
  static const String edit = 'Edit';
  static const String delete = 'Delete';
  static const String noSavedAddresses = 'No saved addresses';
  static const String addAddressToStart =
      'Add a delivery address to get started';
  static const String setAsDefault = 'Set as Default';
  static const String setAsDefaultAddress = 'Set as default address';
  static const String defaultAddressBadge = 'Default';
  static const String addressSaved = '✓ Address saved successfully';
  static const String addressUpdated = '✓ Address updated successfully';
  static const String addressDeleted = 'Address deleted';
  static const String defaultAddressUpdated = 'Default address updated';
  static const String noDefaultAddressSet = 'No default address set';
  static const String removeAddressConfirmPrefix = 'Remove ';
  static const String removeAddressConfirmSuffix = ' address?';
  static const String addressLabelSection = 'ADDRESS LABEL';
  static const String addressLine = 'ADDRESS LINE';
  static const String hintAddressLine = 'e.g. 12 Admiralty Way, Lekki Phase 1';
  static const String labelCity = 'CITY';
  static const String labelState = 'STATE';
  static const String hintCity = 'Lagos';
  static const String hintState = 'Lagos';
  static const String saveAddress = 'Save Address';
  static const String labelHome = 'Home';
  static const String labelWork = 'Work';
  static const String labelOther = 'Other';
  static const String coordinatesAutoSet =
      '📍 Location coordinates auto-set for Victoria Island area';

  // ─── Order status labels ──────────────────────────────────────────────────
  static const String statusDelivered = 'Delivered';
  static const String statusCancelled = 'Cancelled';
  static const String statusPending = 'Pending';
  static const String statusConfirmed = 'Confirmed';
  static const String statusPreparing = 'Preparing';
  static const String statusDispatched = 'Dispatched';
  static const String statusReady = 'Ready for pickup';
  static const String statusPendingPayment = 'Pending payment';
  static const String statusAlmostReady = 'Almost ready';
  static const String statusOutForDelivery = 'Out for delivery';
  static const String statusPartiallyFulfilled = 'Partially fulfilled';
  static const String completePaymentToConfirm =
      'Complete payment to confirm your order';

  // ─── Checkout ─────────────────────────────────────────────────────────────
  static const String checkout = 'Checkout';
  static const String deliveryTab = '🚴 Delivery';
  static const String takeoutTab = '🛍️ Takeout';
  static const String sectionDeliveryAddress = 'DELIVERY ADDRESS';
  static const String useDefaultAddress = '📍 Use Default Address';
  static const String orderForSomeoneElse =
      'Order on behalf of someone inside geofence';
  static const String recipientPhoneNumber = 'RECIPIENT PHONE NUMBER';
  static const String recipientPhoneHint = 'e.g. 08031234567';
  static const String landmarkLabel = 'LANDMARK (OPTIONAL)';
  static const String landmarkHint = 'e.g. Opposite Mega Chicken, black gate';
  static const String enterValidRecipientPhone =
      'Please enter a valid phone number';
  static const String deliveryCoordinatesMissing =
      'Delivery address coordinates not available. '
      'Please re-enter your delivery address.';
  static const String sectionPreparationInstructions =
      'PREPARATION INSTRUCTIONS';
  static const String preparationInstructionsHint =
      'e.g., Make the Cactus Suya extra spicy, no onions...';
  static const String priceBreakdown = 'Price Breakdown';
  static const String deliveryFeeLabel = 'Delivery Fee';
  static const String grandTotal = 'Grand Total';
  static const String proceedToPayment = 'Proceed to Payment 🚀';
  static const String paymentComingSoon = 'Payment coming soon 🚀';
  static const String pleaseLoginToOrder =
      'Please log in to place your order 👋';
  static const String pleaseEnterDeliveryAddress =
      'Please enter a delivery address';
  static const String pleaseEnterValidDeliveryAddress =
      'Please enter a valid delivery address';
  static const String searchingAddresses = 'Searching addresses...';
  static const String noAddressesInZone =
      'No addresses found in our delivery area';
  static const String searchAndSelectAddress = 'Search and select your address';
  static const String pleaseSelectFromSuggestions =
      '⚠️ Please select an address from the suggestions above';
  static const String selectValidAddress =
      'Select a valid delivery address to continue';
  static const String enterDeliveryAddress =
      'Enter your delivery address to continue';
  static const String checkingDeliveryAvailability =
      'Checking delivery availability...';
  static const String couldNotResolveAddress =
      'Could not resolve address. Please try again.';
  static const String useCurrentLocation = 'Use current location';
  static const String locationServiceDisabled =
      'Location services are disabled. Please enable them to use your '
      'current location.';
  static const String locationPermissionDenied =
      'Location permission denied. Please allow location access to use '
      'your current location.';
  static const String couldNotGetCurrentLocation =
      'Could not get your current location. Please try again.';
  static const String deliveringToZone = '✅ Delivering to';
  static const String addressVerifiedSimple = '✅ Address verified';
  static const String deliversToZone = '✅ Delivers to';
  static const String dontDeliverHereShort = '⚠️ We don\'t deliver here yet';
  static const String outsideDeliveryArea = '🚫 Outside delivery area';
  static const String outsideDeliveryAreaMessage =
      'We don\'t deliver to this location yet. Please select an address '
      'within our delivery zones.';
  static const String selectAddressInArea =
      'Please select an address in our delivery area';
  static const String outsideZoneBadge = '⚠️ Outside delivery zone';

  // ─── Payment (Moment) ─────────────────────────────────────────────────────
  static const String tabCard = '💳 Card';
  static const String tabTransfer = '🏦 Transfer';
  static const String tabUssd = '📱 USSD';
  static const String cardNumberHint = '5399 4120 4930 4521';
  static const String expiry = 'MM/YY';
  static const String cvv = 'CVV';
  static const String transferInstructions =
      'Transfer exactly the amount above. Click verification below.';
  static const String selectBank = 'Select your bank';
  static const String ussdDialPrefix = 'Dial ';
  static const String ussdDialSuffix = ' on your phone to complete payment';
  static const String paySecurelyWithMoment = 'Pay Securely with Moment';
  static const String iSentTheMoney = 'I\'ve Sent the Money';
  static const String iDialledTheCode = 'I\'ve Dialled the Code';
  static const String processing = 'Processing...';
  static const String cancelTransaction = 'Cancel Transaction';
  static const String orderPlacedSuccessfully = '🎉 Order placed successfully!';
  static const String paymentFailed = 'Payment failed. Please try again.';
  static const String paymentInitiatedSuccess =
      'Payment initiated successfully.';
  static const String paymentReferenceLabel = 'Reference:';
  static const String preparingPayment = 'Preparing your payment...';
  static const String verifyingPayment = 'Verifying your payment...';
  static const String paymentCancelled = 'Payment cancelled.';
  static const String paymentUnconfirmed =
      "We couldn't confirm your payment yet. Check your orders before paying "
      'again.';
  static const String securePayment = 'Secure Payment';
  static const String loadingPaymentPage = 'Loading payment page...';

  // ─── Change password (logged-in flow) ────────────────────────────────────
  static const String changePassword = 'Change Password';
  static const String security = 'Security';
  static const String labelCurrentPassword = 'CURRENT PASSWORD';
  static const String labelConfirmNewPassword = 'CONFIRM NEW PASSWORD';
  static const String hintCurrentPassword = 'Enter current password';
  static const String hintNewPasswordMin =
      'Enter new password (min. 6 characters)';
  static const String updatePassword = 'Update Password';
  static const String passwordUpdatedSuccessfully =
      'Password updated successfully';
  static const String newPasswordSameAsCurrent =
      'New password must be different from current password';
  static const String sessionExpiredLogin =
      'Session expired. Please log in again.';
  static const String sessionExpired =
      'Your session has expired. Please log in again.';

  // ─── Forgot / Reset password ──────────────────────────────────────────────
  static const String forgotPasswordTitle = 'Forgot Password';
  static const String forgotPasswordLink = 'Forgot Password?';
  static const String forgotPasswordSubtitle =
      'Enter your email or phone number and we\'ll send you a reset code.';
  static const String sendResetCode = 'Send Reset Code';
  static const String enterResetCode = 'Enter Reset Code';
  static const String resetOtpSubtitle =
      'A 6-digit reset code has been sent to your phone and email.';
  static const String setNewPassword = 'Set New Password';
  static const String newPasswordSubtitle =
      'Your new password must be at least 6 characters.';
  static const String labelNewPassword = 'NEW PASSWORD';
  static const String hintNewPassword = 'Enter new password';
  static const String hintConfirmNewPassword = 'Confirm new password';
  static const String resetPassword = 'Reset Password';
  static const String passwordResetSuccess =
      'Password reset successfully! Please log in.';
  static const String rememberYourPassword = 'Remember your password?';
  static const String requestNewCode = 'Request a new code';
  static const String invalidOrExpiredCode =
      'Invalid or expired code. Please request a new one.';

  // ─── Validation errors ────────────────────────────────────────────────────
  static const String errorFieldRequired = 'This field is required';
  static const String errorPasswordMin =
      'Password must be at least 6 characters';
  static const String errorPasswordsMismatch = 'Passwords do not match';
  static const String errorInvalidEmail = 'Enter a valid email address';
  static const String errorPhoneTooShort =
      'Phone number must be at least 11 digits';
  static const String errorPhoneInvalidChars =
      'Phone number contains invalid characters';
  static const String errorInactiveAccount = 'Please verify your account first';

  // ─── Notifications ────────────────────────────────────────────────────────
  static const String notifications = 'Notifications';
  static const String markAllRead = 'Mark all read';
  static const String noNotificationsYet = 'No notifications yet';
  static const String notificationsSubtitle =
      'Order updates and promotions will appear here';
  static const String notificationSettings = 'Notification Settings';
  static const String aboutNotifications = 'About notifications';
  static const String notificationInfoText =
      'Order status notifications are always enabled to keep you updated on '
      'your deliveries. You can control promotional notifications below.';
  static const String orderUpdates = 'Order Updates';
  static const String orderUpdatesSubtitle =
      'Delivery confirmations, status changes';
  static const String promotions = 'Promotions';
  static const String promotionsSubtitle = 'Special deals and offers';
  static const String discounts = 'Discounts';
  static const String discountsSubtitle = 'Exclusive discount notifications';
  static const String seasonalOffers = 'Seasonal Offers';
  static const String seasonalOffersSubtitle =
      'Holiday and seasonal promotions';
  static const String yesterday = 'Yesterday';

  // ─── Outlet / item availability ──────────────────────────────────────────
  static const String currentlyUnavailable = 'Currently Unavailable';
  static const String unavailable = 'Unavailable';
  static const String kitchenUnavailable =
      'This kitchen is currently unavailable';
  static const String itemUnavailable =
      'This item is currently unavailable and cannot be added to cart.';
  static const String kitchenClosed = 'This kitchen is currently closed.';

  // ─── Rider ────────────────────────────────────────────────────────────────
  static const String deliveredBy = 'DELIVERED BY';
  static const String call = 'Call';

  // ─── Ratings ──────────────────────────────────────────────────────────────
  static const String rateThisOrder = '⭐ Rate This Order';
  static const String rateYourOrder = 'Rate Your Order';
  static const String howWasYourFood = 'How was your food?';
  static const String submitRatings = 'Submit Ratings';
  static const String skip = 'Skip';
  static const String thanksForFeedback = '✓ Thanks for your feedback!';
  static const String addComment = 'Add a comment (optional)';
  static const String ratingFailed =
      'Some ratings could not be sent. Please try again.';
  static const String yourLastOrder = 'YOUR LAST ORDER';
  static const String howWereYourMeals = 'How were your meals?';
  static const String rateMeals = 'Rate meals';
  static const String notNow = 'Not now';

  // ─── Refunds ──────────────────────────────────────────────────────────────
  static const String requestRefund = 'Request Refund';
  static const String orderTotalLabel = '💰 Order Total:';
  static const String reasonForRefund = 'REASON FOR REFUND';
  static const String refundReason =
      'Please describe why you are requesting a refund...';
  static const String submitRequest = 'Submit Request';
  static const String refundSubmitted =
      '✓ Refund request submitted. Our team will review within 24-48 hours.';
  static const String somethingWentWrong =
      'Something went wrong. Please try again.';

  // ─── Account deactivation ─────────────────────────────────────────────────
  static const String deactivateAccount = 'Deactivate Account';
  static const String deactivateConfirmTitle = 'Deactivate Account';
  static const String deactivateConfirmMessage =
      'Are you sure you want to deactivate your account? You will be logged '
      'out and will need to contact support to reactivate.';
  static const String accountDeactivated =
      'Your account has been deactivated. We\'re sorry to see you go.';
  static const String deactivate = 'Deactivate';

  // ─── Delete account (permanent) ─────────────────────────────────────────────
  static const String deleteMyAccount = '🗑️ Delete My Account';
  static const String deleteAccountTitle = 'Delete Account';
  static const String deleteAccountWarning =
      'This will permanently delete your account and all associated data. '
      'This action cannot be undone.';
  static const String deleteAccountFinal = 'Are you absolutely sure?';
  static const String deleteAccountFinalWarning =
      'Your account, order history, saved addresses, and all personal data '
      'will be permanently removed. You will not be able to recover this '
      'account.';
  static const String yesDelete = 'Yes, Delete';
  static const String deletePermanently = 'Delete Permanently';
  static const String accountDeleted =
      'Your account has been permanently deleted.';
  static const String userNotFound = 'User not found';
  static const String deleteAccountFailed =
      'Failed to delete account. Please try again.';
}
