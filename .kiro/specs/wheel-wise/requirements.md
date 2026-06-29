# Requirements Document

## Introduction

Wheel Wise is a peer-to-peer marketplace that connects prospective vehicle buyers (Explorers) with real vehicle Owners for a paid in-person meetup, so an Explorer can experience a vehicle before deciding to purchase. This document defines the requirements for the v1 (MVP) release.

The MVP has a single core job: connect two strangers for a paid in-person meetup. An Owner lists a vehicle (motorcycles first; cars allowed), sets availability, and earns money per completed experience. An Explorer browses and searches listings, views Owner and vehicle profiles, books a meetup, and pays a fixed booking fee tied to the vehicle model. The two parties meet in person, the Explorer experiences the vehicle, and afterward both parties rate each other.

Key MVP principles:

- **No time-bound sessions.** A meetup is not clock-bound. The platform facilitates the introduction and the two parties organically spend as much or as little time together as they see fit. There is no enforced duration, no timer, no start/end tracking.
- **Fixed price per vehicle model.** Pricing is set at the platform level per vehicle model (e.g., Royal Enfield Interceptor 650 = a]500, Tata Nexon = a]600). Owners do not choose their own price. This eliminates pricing confusion, anchors trust, and simplifies the Explorer's decision.
- **Responsibility disclaimer at booking.** The Platform facilitates the introduction only and does not handle insurance, liability, or any post-meetup arrangements between the parties.
- **Simulated payments in v1.** Bookings and payments are recorded without moving real money. The data model is designed so a real payment provider (Razorpay) can be added in v2.
- **Trust and safety basics** include identity-verified accounts, Owner profiles with ratings/reviews/completed-experience counts, blind mutual ratings, a report/flag system, and meetup location disclosure only to confirmed parties.

Target geography is India (currency INR), launching hyper-locally in a single city initially.

Technology context (for reference; detailed design lives in the design document): static frontend (HTML, CSS, vanilla JavaScript) hosted on Netlify, with Supabase (Postgres, Supabase Auth, Supabase Storage, and Row Level Security) as the backend.

Out of scope for v1: real payment processing, insurance, AI recommendations, communities, ride events, comparison sessions, brand clubs, maintenance logs, premium memberships, featured listings, financing referrals, accessories marketplace, and handling of solo unsupervised test rides.

## Glossary

- **Platform**: The Wheel Wise system as a whole, including the frontend application and backend services.
- **Account_Service**: The component responsible for account creation, authentication, identity verification, and profile management.
- **Listing_Service**: The component responsible for creating, updating, and managing vehicle listings and availability.
- **Pricing_Service**: The component responsible for maintaining and enforcing platform-level fixed prices per vehicle model.
- **Search_Service**: The component responsible for browsing, searching, and filtering listings.
- **Profile_Service**: The component responsible for presenting Owner profiles and vehicle profiles.
- **Booking_Service**: The component responsible for creating and managing session bookings, including the responsibility disclaimer.
- **Payment_Service**: The component responsible for recording simulated payments and computing payout splits.
- **Experience_Service**: The component responsible for tracking the lifecycle of an in-person experience from scheduled to completed.
- **Rating_Service**: The component responsible for capturing and presenting mutual ratings and reviews using a blind reveal mechanism.
- **Notification_Service**: The component responsible for sending email notifications for booking events, reminders, and system alerts.
- **Moderation_Service**: The component responsible for handling user reports, flags, and moderation actions.
- **User**: A registered person using the Platform, who may act as an Owner, an Explorer, or both.
- **Owner**: A User who lists one or more vehicles and earns money for completed experiences.
- **Explorer**: A User who browses listings, books meetups, and experiences vehicles before purchase.
- **Identity_Verification**: The process of confirming a User's claimed identity using a government-issued identity document.
- **Verification_Status**: The state of a User's identity verification, one of: Unverified, Pending, Verified, Rejected.
- **Listing**: A published record of a vehicle offered by an Owner, including specifications, photos, and availability.
- **Listing_Status**: The state of a Listing, one of: Draft, Published, Unpublished, Suspended, Deleted.
- **Availability_Slot**: A specific date on which an Owner is available for a meetup for a Listing.
- **Booking**: A record that an Explorer has reserved a specific Availability_Slot for a Listing.
- **Booking_Status**: The state of a Booking, one of: Pending, Confirmed, CancelledByExplorer, CancelledByOwner, Expired, Completed, NoShowByExplorer, NoShowByOwner, Disputed.
- **Booking_Fee**: The fixed platform-level amount in INR an Explorer pays to book an experience, determined by the vehicle model.
- **Owner_Payout**: The portion of the Booking_Fee credited to the Owner for a completed experience (80% of the Booking_Fee).
- **Platform_Commission**: The portion of the Booking_Fee retained by the Platform (20% of the Booking_Fee).
- **Simulated_Payment**: A recorded payment and payout that reflects amounts and splits without transferring real money.
- **Payment_Status**: The state of a Simulated_Payment, one of: Simulated, Payable, Refunded, Held.
- **Experience**: The in-person meetup in which an Explorer experiences a vehicle with the Owner. Not time-bound.
- **Responsibility_Disclaimer**: The notice stating that the Platform only facilitates the introduction and that the parties are responsible for anything occurring during and after the meetup.
- **Rating**: A numeric score, expressed as an integer from 1 to 5, given by one party about the other after a completed Experience.
- **Review**: Optional free-text feedback of at most 1000 characters accompanying a Rating.
- **Blind_Rating_Window**: The 7-day period after an Experience is completed during which both parties may submit ratings. Ratings are hidden from both parties until either both have submitted or the window closes, whichever comes first.
- **Meetup_Details**: Owner-provided text (address, landmark, instructions) disclosed only to parties of a Confirmed Booking.
- **Report**: A flag raised by a User against another User or a Listing, with a category and description, for Platform moderation review.
- **Model_Price**: The platform-defined fixed Booking_Fee for a specific vehicle model (brand + model combination).
- **Minimum_Fee**: The lowest allowed Model_Price, set at a]400.
- **Maximum_Fee**: The highest allowed Model_Price, set at a]99,999.

## Requirements

### Requirement 1: Account Creation and Identity Verification

**User Story:** As a new User, I want to create an account and verify my identity, so that I can participate on the Platform as a trusted member.

#### Acceptance Criteria

1. WHEN a visitor submits a registration request with a full name between 2 and 100 characters, an email address between 1 and 254 characters, and a password between 8 and 128 characters, THE Account_Service SHALL create a User account with Verification_Status set to Unverified and send a verification email to the provided address.
2. IF a visitor submits a registration request with an email address that already belongs to an existing User account, THEN THE Account_Service SHALL reject the request and return a message stating that the email address is already registered.
3. IF a visitor submits a registration request with an email address that does not conform to a valid email format or that is longer than 254 characters, THEN THE Account_Service SHALL reject the request and return a message stating that the email address is invalid.
4. IF a visitor submits a registration request with a password shorter than 8 characters or longer than 128 characters, THEN THE Account_Service SHALL reject the request and return a message stating that the password must be between 8 and 128 characters.
5. WHEN a registered User submits valid login credentials, THE Account_Service SHALL authenticate the User and establish an authenticated session.
6. IF a User submits login credentials that do not match a registered account, THEN THE Account_Service SHALL reject the login attempt and return a generic message stating that the credentials are invalid, without revealing whether the email exists.
7. IF a User submits 5 failed login attempts for the same account within a 15-minute window, THEN THE Account_Service SHALL lock the account for 15 minutes and reject further login attempts during the lockout period with a message stating that the account is temporarily locked.
8. WHEN an authenticated User submits a government-issued identity document in a supported image format (JPEG, PNG) or PDF with a file size of 10 MB or less for verification, THE Account_Service SHALL set the User's Verification_Status to Pending and store the submitted document.
9. IF an authenticated User submits an identity document in an unsupported format or with a file size greater than 10 MB, THEN THE Account_Service SHALL reject the submission, leave the User's Verification_Status unchanged, and return a message stating that the document format is unsupported or the file size exceeds 10 MB.
10. WHEN an authorized reviewer approves a submitted identity document, THE Account_Service SHALL set the User's Verification_Status to Verified and send a notification email to the User.
11. WHEN an authorized reviewer rejects a submitted identity document, THE Account_Service SHALL set the User's Verification_Status to Rejected, record a rejection reason, and send a notification email to the User with the reason.
12. WHILE a User has a Verification_Status other than Verified, THE Account_Service SHALL prevent the User from publishing a Listing and from confirming a Booking.
13. IF a User's Verification_Status is changed from Verified to Rejected (revocation), THE Account_Service SHALL immediately unpublish all of the User's Published Listings, cancel all of the User's Pending Bookings (as both Owner and Explorer), and send a notification email explaining the revocation.

### Requirement 2: User Profile Management

**User Story:** As a User, I want to set up and manage my profile, so that other Users can see who I am and trust me.

#### Acceptance Criteria

1. WHEN an authenticated User updates their profile with a display name between 2 and 50 characters, THE Account_Service SHALL store the display name and return a confirmation.
2. WHEN an authenticated User uploads a profile photo in JPEG or PNG format no larger than 5 MB, THE Account_Service SHALL store the photo and associate it with the User's profile.
3. IF an authenticated User uploads a profile photo in an unsupported format or larger than 5 MB, THEN THE Account_Service SHALL reject the upload and return a message stating the format or size constraint.
4. WHEN an authenticated User updates their phone number (Indian mobile number, 10 digits starting with 6-9), THE Account_Service SHALL store the phone number.
5. IF a User updates their phone number to a value that does not match the format of a valid Indian mobile number, THEN THE Account_Service SHALL reject the update and return a message stating the phone number format is invalid.
6. WHEN an authenticated User updates their city, THE Account_Service SHALL store the city and return a confirmation.
7. THE Account_Service SHALL require a display name and city before a User can publish a Listing or book an experience.

### Requirement 3: Owner Vehicle Listing Management

**User Story:** As an Owner, I want to create and manage vehicle listings, so that Explorers can discover and book experiences with my vehicle.

#### Acceptance Criteria

1. WHEN a Verified Owner submits a new Listing with vehicle type (motorcycle or car), brand, model, a year between 1900 and the current calendar year inclusive, city, and between 1 and 10 photos where each photo is no larger than 10 MB in JPEG or PNG format, THE Listing_Service SHALL create the Listing with a status of Draft.
2. IF an Owner submits a new Listing that is missing the vehicle type, brand, model, year, city, or any photo, THEN THE Listing_Service SHALL reject the submission and return a message identifying each missing required field.
3. WHERE the vehicle type of a Listing is motorcycle or car, THE Listing_Service SHALL accept the Listing.
4. IF an Owner submits a Listing with a vehicle type other than motorcycle or car, THEN THE Listing_Service SHALL reject the submission and return a message stating that only motorcycles and cars are supported.
5. WHEN a Verified Owner publishes a Draft Listing that includes at least one Availability_Slot and whose vehicle model (brand + model combination) has an associated Model_Price in the Pricing_Service, THE Listing_Service SHALL set the Listing status to Published.
6. IF an Owner attempts to publish a Draft Listing whose vehicle model does not have an associated Model_Price, THEN THE Listing_Service SHALL reject the publish attempt, keep the Listing in Draft status, and return a message stating that the Platform has not yet set a price for this vehicle model and to contact support.
7. WHEN an Owner updates the details of a Listing the Owner owns, THE Listing_Service SHALL save the updated details, preserve the Listing's existing status, and return a confirmation that the update succeeded.
8. IF a User attempts to update or delete a Listing the User does not own, THEN THE Listing_Service SHALL reject the request, leave the Listing unchanged, and return an authorization error.
9. WHEN an Owner unpublishes a Published Listing, THE Listing_Service SHALL set the Listing status to Unpublished and SHALL prevent new Bookings against that Listing.
10. THE Listing_Service SHALL store uploaded vehicle photos in Platform-managed storage and associate each photo with the corresponding Listing.
11. IF an Owner submits a Listing with a year outside the range of 1900 to the current calendar year inclusive, THEN THE Listing_Service SHALL reject the submission, retain any previously saved Listing details, and return a message stating that the year must be between 1900 and the current calendar year inclusive.
12. IF an Owner submits a Listing with fewer than 1 photo, more than 10 photos, or any photo larger than 10 MB or in an unsupported format, THEN THE Listing_Service SHALL reject the submission, retain any previously saved Listing details, and return a message stating that a Listing requires between 1 and 10 photos, each no larger than 10 MB in JPEG or PNG format.
13. IF an Owner attempts to publish a Draft Listing that has no Availability_Slot, THEN THE Listing_Service SHALL reject the publish attempt, keep the Listing status as Draft, and return a message stating that at least one Availability_Slot is required.
14. IF storing an uploaded vehicle photo in Platform-managed storage fails, THEN THE Listing_Service SHALL reject the photo upload, leave the Listing's existing photos unchanged, and return a message indicating that the photo could not be stored.

### Requirement 4: Platform-Level Pricing

**User Story:** As the Platform, I want to maintain fixed prices per vehicle model, so that pricing is consistent, trustworthy, and not subject to individual Owner manipulation.

#### Acceptance Criteria

1. THE Pricing_Service SHALL maintain a catalog of Model_Prices, where each entry maps a unique vehicle model (brand + model combination) to a fixed Booking_Fee in INR.
2. WHEN an authorized Platform administrator sets a Model_Price, THE Pricing_Service SHALL validate that the fee is between the Minimum_Fee of a]400 and the Maximum_Fee of a]99,999 inclusive, and store the Model_Price.
3. IF an administrator sets a Model_Price below a]400 or above a]99,999, THEN THE Pricing_Service SHALL reject the value and return a message stating the allowed range.
4. WHEN a Listing is Published, THE Listing_Service SHALL display the Booking_Fee retrieved from the Pricing_Service based on the Listing's vehicle model (brand + model combination).
5. IF the Pricing_Service does not have a Model_Price for a given vehicle model, THE Listing_Service SHALL NOT allow the Listing to be Published and SHALL display a message stating that the Platform has not yet set a price for this model.
6. WHEN a Model_Price is updated by an administrator, THE Pricing_Service SHALL apply the new price to all future Bookings for that model. Existing Confirmed Bookings SHALL retain the price recorded at the time of booking.
7. THE Pricing_Service SHALL expose the price catalog to the frontend so that Explorers can see the fixed fee before booking.

### Requirement 5: Availability Management

**User Story:** As an Owner, I want to set availability dates for my listings, so that Explorers know when I am available for a meetup.

#### Acceptance Criteria

1. WHEN an Owner adds an Availability_Slot to a Listing the Owner owns with a date in the future (at least the next calendar day) and no more than 90 days from the current date, THE Listing_Service SHALL store the Availability_Slot associated with the Listing and return a confirmation.
2. IF an Owner adds an Availability_Slot with a date that is today, in the past, or more than 90 days from the current date, THEN THE Listing_Service SHALL reject the slot, retain existing Availability_Slots unchanged, and return a message stating that the date must be between tomorrow and 90 days from today.
3. IF an Owner adds an Availability_Slot for a date that already has an Availability_Slot on the same Listing, THEN THE Listing_Service SHALL reject the slot and return a message stating that an Availability_Slot already exists for that date.
4. WHEN an Owner removes an Availability_Slot that has no associated Booking with Booking_Status of Pending or Confirmed, THE Listing_Service SHALL delete the Availability_Slot and return a confirmation.
5. IF an Owner attempts to remove an Availability_Slot that has an associated Booking with Booking_Status of Pending or Confirmed, THEN THE Listing_Service SHALL reject the removal, retain the Availability_Slot, and return a message stating that the slot has an active Booking and must be cancelled first.
6. WHEN an Owner adds multiple Availability_Slots in bulk (up to 30 dates at once), THE Listing_Service SHALL validate each individually and store all valid slots, rejecting only those that fail validation with specific error messages per rejected date.

### Requirement 6: Explorer Search and Filtering

**User Story:** As an Explorer, I want to search and filter published listings, so that I can find a relevant vehicle to experience.

#### Acceptance Criteria

1. WHEN an Explorer requests the listings view without filters, THE Search_Service SHALL return all Listings that have a status of Published, ordered by most recently published first.
2. THE Search_Service SHALL exclude Listings with a status of Draft, Unpublished, Suspended, or Deleted from search results.
3. WHEN an Explorer applies a city filter, THE Search_Service SHALL return only Published Listings whose city is a case-insensitive exact match to the selected city.
4. WHEN an Explorer applies a vehicle type filter of motorcycle or car, THE Search_Service SHALL return only Published Listings whose vehicle type matches the selected type.
5. WHEN an Explorer applies a Booking_Fee range filter with a minimum amount of a]400 or more and a maximum amount greater than or equal to the minimum amount, THE Search_Service SHALL return only Published Listings whose Model_Price is greater than or equal to the minimum amount and less than or equal to the maximum amount.
6. WHEN an Explorer applies a brand filter, THE Search_Service SHALL return only Published Listings whose brand is a case-insensitive exact match to the selected brand.
7. WHEN an Explorer applies a model filter, THE Search_Service SHALL return only Published Listings whose model is a case-insensitive exact match to the selected model.
8. WHEN an Explorer applies a verified-owner filter, THE Search_Service SHALL return only Published Listings whose Owner has a Verification_Status of Verified.
9. WHEN an Explorer applies an availability filter with a specific date, THE Search_Service SHALL return only Published Listings that have an available (unbooked) Availability_Slot on that date.
10. WHEN an Explorer applies multiple filters together, THE Search_Service SHALL return only Published Listings that satisfy every applied filter.
11. IF no Published Listing satisfies the applied filters, THEN THE Search_Service SHALL return an empty result set and a message stating that no listings match the criteria.
12. IF an Explorer applies a Booking_Fee range filter whose minimum amount is below a]400, whose maximum amount is below a]400, or whose minimum amount is greater than its maximum amount, THEN THE Search_Service SHALL reject the filter, retain the previously returned result set unchanged, and return a message stating that the Booking_Fee range is invalid.
13. THE Search_Service SHALL paginate results, returning at most 20 Listings per page, with navigation to subsequent pages.

### Requirement 7: Viewing Owner and Vehicle Profiles

**User Story:** As an Explorer, I want to view detailed Owner and vehicle profiles, so that I can assess trust and decide whether to book.

#### Acceptance Criteria

1. WHEN an Explorer opens a vehicle profile for a Published Listing, THE Profile_Service SHALL display the vehicle type, brand, model, year, city, Booking_Fee (from the Pricing_Service), up to 10 photos, and all Availability_Slots with a date on or after the current date that are not yet booked.
2. WHEN an Explorer opens an Owner profile, THE Profile_Service SHALL display the Owner's display name, profile photo, Verification_Status, average Rating rounded to one decimal place on a scale of 1.0 to 5.0, count of completed Experiences, member-since date, and up to 50 most recently published Reviews ordered from newest to oldest.
3. WHERE an Owner has a Verification_Status of Verified, THE Profile_Service SHALL display a verification badge on the Owner profile.
4. WHERE an Owner has zero completed Experiences, THE Profile_Service SHALL display a completed Experiences count of zero and SHALL display an indication that no Ratings are available yet.
5. IF an Explorer requests a profile for a Listing that is not Published, THEN THE Profile_Service SHALL return a message indicating that the listing is not available and SHALL NOT display any vehicle or Owner profile details.
6. IF an Explorer requests a profile for a Listing or Owner that does not exist, THEN THE Profile_Service SHALL return a message indicating that the requested profile could not be found.
7. IF a Published Listing has no Availability_Slots with a date on or after the current date, THEN THE Profile_Service SHALL display an indication that no availability is currently offered.
8. THE Profile_Service SHALL NOT display the Owner's phone number, email, or meetup location details on the public profile. These are disclosed only after a Booking is Confirmed.

### Requirement 8: Booking Flow with Responsibility Disclaimer

**User Story:** As an Explorer, I want to book an available meetup and acknowledge the responsibility disclaimer, so that I can reserve an in-person experience while understanding the Platform's limited role.

#### Acceptance Criteria

1. WHEN a Verified Explorer selects an available Availability_Slot for a Published Listing, THE Booking_Service SHALL present a booking summary that includes the Booking_Fee (from the Pricing_Service for that model), the selected date, and the full text of the Responsibility_Disclaimer.
2. THE Booking_Service SHALL treat the Responsibility_Disclaimer as un-acknowledged by default until the Explorer performs an explicit acknowledgment action (checkbox or equivalent).
3. IF an Explorer attempts to confirm a Booking without acknowledging the Responsibility_Disclaimer, THEN THE Booking_Service SHALL NOT create a Booking and SHALL return a message stating that acknowledgment of the Responsibility_Disclaimer is required.
4. WHEN a Verified Explorer confirms a Booking for an available Availability_Slot and acknowledges the Responsibility_Disclaimer, THE Booking_Service SHALL create a Booking with Booking_Status of Pending, record the acknowledgment with a UTC timestamp accurate to the second, and send an email notification to the Owner.
5. IF an Explorer attempts to book an Availability_Slot that is already reserved by a Confirmed or Pending Booking, THEN THE Booking_Service SHALL NOT create a Booking and SHALL return a message stating that the slot is no longer available.
6. IF an Explorer whose Verification_Status is not Verified attempts to create a Booking, THEN THE Booking_Service SHALL NOT create a Booking and SHALL return a message stating that Verified status is required to book.
7. IF an Explorer attempts to book the Explorer's own Listing, THEN THE Booking_Service SHALL NOT create a Booking and SHALL return a message stating that an Owner cannot book their own Listing.
8. WHEN an Owner accepts a Pending Booking for a Listing the Owner owns, THE Booking_Service SHALL set the Booking_Status to Confirmed, send an email notification to the Explorer with the Meetup_Details, and create an associated Experience record.
9. WHEN an Owner declines a Pending Booking for a Listing the Owner owns, THE Booking_Service SHALL set the Booking_Status to CancelledByOwner, release the associated Availability_Slot so that it returns to available status, and send an email notification to the Explorer.
10. THE Booking_Service SHALL display the full text of the Responsibility_Disclaimer: "Wheel Wise facilitates the introduction between Owner and Explorer only. The Platform does not provide insurance, assume liability, or handle any arrangements, disputes, or incidents that occur during or after the meetup. Both parties participate at their own risk and are solely responsible for their own safety and conduct."
11. IF a Pending Booking has not been accepted or declined by the Owner within 24 hours of its creation, THEN THE Booking_Service SHALL set the Booking_Status to Expired, release the associated Availability_Slot, and send an email notification to both parties.
12. IF an Explorer has 3 or more active (Pending or Confirmed) Bookings, THEN THE Booking_Service SHALL NOT allow the Explorer to create a new Booking and SHALL return a message stating that the maximum number of active bookings has been reached.

### Requirement 9: Explorer Booking Cancellation

**User Story:** As an Explorer, I want to cancel a booking I no longer need, so that the Owner's slot is freed up and I understand any refund implications.

#### Acceptance Criteria

1. WHEN an Explorer cancels a Pending Booking (not yet accepted by the Owner), THE Booking_Service SHALL set the Booking_Status to CancelledByExplorer, release the Availability_Slot, and mark the Simulated_Payment (if any) as Refunded.
2. WHEN an Explorer cancels a Confirmed Booking at least 24 hours before the Availability_Slot date, THE Booking_Service SHALL set the Booking_Status to CancelledByExplorer, release the Availability_Slot, mark the Simulated_Payment as Refunded, and send an email notification to the Owner.
3. WHEN an Explorer cancels a Confirmed Booking less than 24 hours before the Availability_Slot date, THE Booking_Service SHALL set the Booking_Status to CancelledByExplorer, release the Availability_Slot, set the Simulated_Payment status to Payable (Owner keeps the fee as a late-cancellation penalty), and send an email notification to the Owner.
4. IF an Explorer attempts to cancel a Booking that is already in a terminal state (Completed, NoShowByExplorer, NoShowByOwner, Expired, CancelledByExplorer, CancelledByOwner, Disputed), THEN THE Booking_Service SHALL reject the cancellation and return a message stating that the Booking cannot be cancelled in its current state.
5. THE Booking_Service SHALL record the cancellation timestamp and reason (optional free-text up to 500 characters) for audit purposes.

### Requirement 10: Meetup Location and Communication

**User Story:** As an Owner and Explorer with a confirmed booking, I want to know where to meet, so that the experience can happen smoothly.

#### Acceptance Criteria

1. WHEN an Owner creates or updates a Listing, THE Listing_Service SHALL allow the Owner to provide Meetup_Details: a text field of up to 500 characters describing the meetup location (address, landmark, instructions).
2. THE Listing_Service SHALL NOT display Meetup_Details on the public Listing profile or search results.
3. WHEN a Booking is set to Confirmed, THE Booking_Service SHALL disclose the Meetup_Details to the Explorer via the booking confirmation page and the notification email.
4. IF an Owner has not provided Meetup_Details for a Listing, THEN THE Listing_Service SHALL NOT allow the Listing to be Published and SHALL return a message stating that meetup location details are required.
5. WHEN an Owner updates the Meetup_Details for a Listing that has Confirmed Bookings, THE Booking_Service SHALL send an email notification to all Explorers with Confirmed Bookings for that Listing informing them of the updated meetup location.

### Requirement 11: Notification System

**User Story:** As a User, I want to receive timely email notifications for booking events and reminders, so that I do not miss important actions.

#### Acceptance Criteria

1. WHEN a new Booking is created (Pending), THE Notification_Service SHALL send an email to the Owner within 60 seconds containing the Explorer's display name, the vehicle name, the selected date, and a link to accept or decline.
2. WHEN a Booking is Confirmed by the Owner, THE Notification_Service SHALL send an email to the Explorer within 60 seconds containing the booking date, the Meetup_Details, and the Owner's display name.
3. WHEN a Booking is declined by the Owner (CancelledByOwner), THE Notification_Service SHALL send an email to the Explorer within 60 seconds stating that the booking was not accepted.
4. WHEN a Booking is cancelled by the Explorer (CancelledByExplorer), THE Notification_Service SHALL send an email to the Owner within 60 seconds.
5. WHEN a Confirmed Booking's date is 24 hours away, THE Notification_Service SHALL send a reminder email to both the Owner and the Explorer with the meetup date and location details.
6. WHEN a Booking expires due to Owner inaction (24-hour window), THE Notification_Service SHALL send an email to both parties stating the booking has expired.
7. WHEN an Experience is marked Completed, THE Notification_Service SHALL send an email to both parties prompting them to submit a rating within the 7-day Blind_Rating_Window.
8. WHEN a User's Verification_Status changes, THE Notification_Service SHALL send an email to the User with the new status and any relevant reason.
9. THE Notification_Service SHALL NOT include sensitive information (full phone numbers, identity documents, payment details) in email content.

### Requirement 12: Simulated Payment and Owner Payout Split

**User Story:** As an Explorer and an Owner, I want booking payments and payouts to be recorded with the correct split, so that the financial outcome is transparent even though no real money moves in v1.

#### Acceptance Criteria

1. WHEN an Explorer confirms a Booking, THE Payment_Service SHALL automatically create a Simulated_Payment record using the Model_Price for the Listing's vehicle model, set its Payment_Status to Simulated, and SHALL NOT initiate any real money transfer.
2. WHEN a Simulated_Payment is created, THE Payment_Service SHALL compute the Owner_Payout as 80 percent of the Booking_Fee rounded to two decimal places using banker's rounding, and SHALL compute the Platform_Commission as the Booking_Fee minus the rounded Owner_Payout, such that Owner_Payout plus Platform_Commission equals the Booking_Fee exactly.
3. THE Payment_Service SHALL represent each Simulated_Payment's status as one of the enumerated Payment_Status values: Simulated, Payable, Refunded, or Held.
4. IF a payment record is requested for a Booking that already has a Simulated_Payment, THEN THE Payment_Service SHALL reject the duplicate, preserve the existing Simulated_Payment unchanged, and return a message indicating a payment already exists for the Booking.
5. WHEN an Experience associated with a Booking is marked Completed, THE Payment_Service SHALL set the associated Payment_Status to Payable within 5 seconds of the transition.
6. IF a Booking is CancelledByExplorer more than 24 hours before the Availability_Slot date OR CancelledByOwner OR Expired, THEN THE Payment_Service SHALL set the Payment_Status to Refunded, set the Owner_Payout to a]0.00, and retain the original Booking_Fee value for audit purposes.
7. IF a Booking is CancelledByExplorer less than 24 hours before the Availability_Slot date, THEN THE Payment_Service SHALL set the Payment_Status to Payable (late-cancellation penalty to Owner).
8. IF a Booking is marked NoShowByExplorer, THEN THE Payment_Service SHALL set the Payment_Status to Payable (Owner receives payout because Explorer did not attend).
9. IF a Booking is marked NoShowByOwner, THEN THE Payment_Service SHALL set the Payment_Status to Refunded (Explorer receives refund because Owner did not attend).
10. IF a Booking is Disputed, THEN THE Payment_Service SHALL set the Payment_Status to Held until a Platform moderator resolves the dispute.
11. THE Payment_Service SHALL persist all monetary amounts in INR with exactly two decimal places and SHALL provide nullable payment-provider fields that remain unset until a future release populates them.

### Requirement 13: Conducting and Completing an Experience

**User Story:** As an Owner and an Explorer, I want to confirm that our meetup happened, so that the Platform records when a session genuinely occurred.

#### Acceptance Criteria

1. WHEN a Booking reaches Booking_Status of Confirmed, THE Experience_Service SHALL create an Experience associated with the Booking with a status of Scheduled within 5 seconds.
2. WHEN the scheduled date of an Experience arrives, THE Experience_Service SHALL change the Experience status from Scheduled to InProgress.
3. WHILE the Experience status is InProgress, WHEN the Owner and the Explorer have each submitted a completion confirmation for the same Experience, THE Experience_Service SHALL set the Experience status to Completed and set the associated Booking_Status to Completed.
4. IF only one party has submitted a completion confirmation for an Experience, THEN THE Experience_Service SHALL keep the Experience status as InProgress until the second party submits a completion confirmation or the confirmation window closes.
5. IF neither party has submitted a completion confirmation within 48 hours after the Experience scheduled date, THEN THE Experience_Service SHALL set the Experience status to Expired and the Booking_Status to Expired.
6. WHEN one party submits a completion confirmation but the other party does not within 48 hours after the Experience scheduled date, THE Experience_Service SHALL auto-complete the Experience (set status to Completed) and set the Booking_Status to Completed, since the confirming party attests the meetup occurred.
7. WHEN an Experience is set to Completed, THE Experience_Service SHALL increment the Owner's count of completed Experiences by exactly one.
8. WHEN the scheduled date has passed and the Experience status is InProgress, EITHER party SHALL be able to mark the Booking as NoShow (NoShowByExplorer if the Explorer did not attend, NoShowByOwner if the Owner did not attend).
9. IF both parties attempt to mark the other as NoShow for the same Experience, THEN THE Experience_Service SHALL set the Booking_Status to Disputed and the Payment_Status to Held, and flag the Booking for moderator review.
10. IF a User attempts to submit a completion confirmation for an Experience that the User is not a party to, THEN THE Experience_Service SHALL reject the request and return an authorization error.
11. IF a User attempts to submit a completion confirmation for an Experience that is not in InProgress status, THEN THE Experience_Service SHALL reject the confirmation and return a message indicating that completion can only be confirmed while the Experience is InProgress.

### Requirement 14: Mutual Rating and Reviews (Blind Reveal)

**User Story:** As an Owner and an Explorer, I want to rate and review each other after an experience with ratings hidden until both submit, so that neither party's rating influences the other and future Users can trust the reputation signals.

#### Acceptance Criteria

1. WHEN an Experience is set to Completed, THE Rating_Service SHALL open a 7-day Blind_Rating_Window during which both the Owner and the Explorer may each submit one Rating (integer 1 to 5) and an optional Review (at most 1000 characters) about the other party.
2. WHILE the Blind_Rating_Window is open, THE Rating_Service SHALL NOT reveal either party's submitted Rating or Review to the other party.
3. WHEN both the Owner and the Explorer have submitted their Ratings for the same Experience (regardless of whether the window has closed), THE Rating_Service SHALL immediately reveal both Ratings and Reviews to both parties and publish them to the respective profiles.
4. WHEN the 7-day Blind_Rating_Window closes, THE Rating_Service SHALL reveal any submitted Ratings and Reviews (even if only one party submitted) and publish them to the respective profiles.
5. IF a User submits a Rating with a value that is not an integer from 1 to 5, THEN THE Rating_Service SHALL reject the Rating and return a message stating that the Rating must be an integer between 1 and 5.
6. IF a User attempts to submit a Rating for an Experience that has not been Completed, THEN THE Rating_Service SHALL reject the submission and return a message stating that Ratings are allowed only after completion.
7. IF a User attempts to submit more than one Rating for the same Experience about the same party, THEN THE Rating_Service SHALL reject the additional submission and return a message stating that a Rating has already been submitted.
8. WHEN a Rating about a rated party is published (revealed), THE Rating_Service SHALL recompute and store that rated party's average Rating as the arithmetic mean of all published Ratings about that party, rounded to one decimal place.
9. WHEN a Review is published, THE Rating_Service SHALL display the published Reviews on the rated party's profile in reverse chronological order by submission timestamp.
10. IF a User attempts to submit a Rating for an Experience the User is not a party to, THEN THE Rating_Service SHALL reject the submission and return an authorization error.
11. IF a User submits a Review that exceeds 1000 characters, THEN THE Rating_Service SHALL reject the Review and return a message stating that the Review must not exceed 1000 characters.
12. IF a User submits a Rating after the 7-day Blind_Rating_Window has closed, THEN THE Rating_Service SHALL reject the submission and return a message stating that the rating period has ended.

### Requirement 15: Reporting and Moderation

**User Story:** As a User, I want to report inappropriate behavior or misleading listings, so that the Platform can take action and maintain community trust.

#### Acceptance Criteria

1. WHEN an authenticated User submits a Report against another User or a Listing, providing a category (one of: Harassment, Fraud, MisleadingListing, NoShow, SafetyConcern, Other) and a description of at most 2000 characters, THE Moderation_Service SHALL create the Report, associate it with the reporter and the target, and return a confirmation with a report reference ID.
2. IF a User submits a Report without a category or with a description exceeding 2000 characters, THEN THE Moderation_Service SHALL reject the Report and return a message identifying the invalid field.
3. IF a User attempts to submit more than 3 Reports in a 24-hour period, THEN THE Moderation_Service SHALL reject the Report and return a message stating that the reporting limit has been reached and to try again later.
4. WHEN a Report is submitted, THE Moderation_Service SHALL NOT reveal the reporter's identity to the reported party.
5. WHEN an authorized moderator reviews a Report and takes action, THE Moderation_Service SHALL update the Report status to Resolved and record the action taken (one of: Warning, ListingSuspended, AccountSuspended, Dismissed).
6. IF a moderator suspends a Listing (sets Listing_Status to Suspended), THE Listing_Service SHALL immediately remove it from search results and prevent new Bookings against it.
7. IF a moderator suspends a User account, THE Account_Service SHALL prevent the User from logging in, immediately unpublish all of the User's Listings, and cancel all of the User's Pending/Confirmed Bookings with Payment_Status set to Refunded.
8. THE Moderation_Service SHALL allow a User to block another User. A blocked User SHALL NOT be able to book the blocking User's Listings, and the blocking User SHALL NOT see the blocked User's Listings in search results.

### Requirement 16: Trust and Safety Basics

**User Story:** As a User, I want core trust and safety protections enforced, so that I can interact with strangers on the Platform with reduced risk.

#### Acceptance Criteria

1. IF a User attempts to publish a Listing or confirm a Booking while the User's Verification_Status is not Verified, THEN THE Platform SHALL reject the action and display an error message indicating that Verified status is required.
2. WHEN a User opens an Owner profile, THE Platform SHALL display the Owner's Verification_Status, the Owner's average Rating rounded to one decimal place on a scale of 1.0 to 5.0, the integer count of completed Experiences, and the member-since date.
3. IF a User attempts to modify a Listing, Booking, or Rating record that the User does not own and is not a party to, THEN THE Platform SHALL reject the modification, leave the target record unchanged, and display an error message indicating the action is not permitted.
4. WHEN any Booking is created, THE Platform SHALL record the acknowledged Responsibility_Disclaimer for that Booking together with a creation timestamp accurate to the second, and SHALL block creation of the Booking until the Responsibility_Disclaimer has been acknowledged.
5. THE Platform SHALL restrict access to stored identity documents and verification data so that they are readable only by the owning User and authorized Platform processes, and SHALL deny all other access requests.
6. WHEN a User opens an Owner profile for an Owner that has zero completed Experiences, THE Platform SHALL display a completed Experiences count of 0 and indicate that no average Rating is available.
7. THE Platform SHALL enforce Row Level Security policies on all database tables such that Users can only read and modify records they are authorized to access.
8. THE Platform SHALL rate-limit API endpoints: maximum 100 requests per minute per authenticated User, maximum 20 requests per minute per unauthenticated visitor. Exceeding the limit SHALL return a 429 status and a message stating to try again later.
9. THE Platform SHALL sanitize all user-provided text inputs (display names, reviews, descriptions, meetup details) to prevent stored XSS attacks before persisting them.
10. THE Platform SHALL enforce HTTPS for all communications between the frontend and backend.
