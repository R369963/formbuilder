/**
 * Ozonetech - Premium Frontend JavaScript Controller
 * Powered by Firebase Firestore and Dynamic Bootstrap
 */

import { initializeApp } from "https://www.gstatic.com/firebasejs/10.8.0/firebase-app.js";
import { getFirestore, collection, addDoc, getDocs, query, orderBy, limit, doc, getDoc } from "https://www.gstatic.com/firebasejs/10.8.0/firebase-firestore.js";

// Official Firebase Credentials extracted from firebase_options.dart
const firebaseConfig = {
  apiKey: "AIzaSyDjIARW0aDR_WU4g8pfP52wUeUiPtIGXes",
  authDomain: "systemtech-863e4.firebaseapp.com",
  projectId: "systemtech-863e4",
  storageBucket: "systemtech-863e4.firebasestorage.app",
  messagingSenderId: "726867575427",
  appId: "1:726867575427:web:b63918ba1f9a19ac5011b6",
  measurementId: "G-FPTE7GEK35"
};

// Initialize Firebase
let app, db;
try {
  app = initializeApp(firebaseConfig);
  db = getFirestore(app);
  console.log("Firebase & Firestore initialized successfully for Form Builder!");
} catch (error) {
  console.error("Firebase Initialization Failed: ", error);
}

// Global Variables
let currentSelectedRating = 5;

// Default reviews to seed if Firebase collection is empty
const defaultReviews = [
   
  // {
  //   name: "Basavaraj S Kamnhalli",
  //   role: "Founder, Form Builder",
  //   rating: 5,
  //   text: "Building custom client forms used to take our developers days. Now, as non-technical admins, we deploy premium sections and visual dashboards instantly. Paying the price of just one coffee is an absolute steal for this level of power!",
  //   timestamp: new Date()
  // },
  // {
  //   name: "Sheethal Shetty",
  //   role: "sales coordinator & Manger, Form Builder",
  //   rating: 5,
  //   text: "The field audit template resolved all our localization problems. With built-in translation service, our multi-lingual teams fill out inspections in their native languages. Exceptional product, saved us ₹5,00,000 in dev costs!",
  //   timestamp: new Date()
  // }
];

document.addEventListener("DOMContentLoaded", () => {
  // 1. Initialize UI Handlers
  setupTabs();
  setupStarRating();
  setupModals();
  setupAlert();
  
  // 2. Fetch and Seed Reviews
  loadSaaSReviews();

  // 3. Setup Form Listeners
  setupContactForm();
  setupFeedbackForm();

  // 4. Setup Flutter Bootstrapping
  setupFlutterBootstrapper();

  // 5. Apply Dynamic SEO
  applyDynamicSEO();
});

// Setup Alert Notification
function setupAlert() {
  const alertEl = document.createElement("div");
  alertEl.id = "alert-popup";
  alertEl.className = "alert-popup";
  alertEl.innerHTML = `
    <svg width="24" height="24" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"></path></svg>
    <span id="alert-message">Success!</span>
  `;
  document.body.appendChild(alertEl);
}

function showAlert(message, type = "success") {
  const alertEl = document.getElementById("alert-popup");
  const alertMsg = document.getElementById("alert-message");
  alertMsg.innerText = message;
  
  if (type === "error") {
    alertEl.style.borderLeftColor = "#ef4444";
    alertEl.querySelector("svg").style.color = "#ef4444";
  } else {
    alertEl.style.borderLeftColor = "var(--accent)";
    alertEl.querySelector("svg").style.color = "var(--accent)";
  }

  alertEl.classList.add("active");
  setTimeout(() => {
    alertEl.classList.remove("active");
  }, 4000);
}

// 1. Problem Solver Tabs
function setupTabs() {
  const tabs = document.querySelectorAll(".problem-tab");
  const contents = document.querySelectorAll(".solution-content");

  tabs.forEach(tab => {
    tab.addEventListener("click", () => {
      // Remove active from all tabs & contents
      tabs.forEach(t => t.classList.remove("active"));
      contents.forEach(c => c.classList.remove("active"));

      // Add active to current
      tab.classList.add("active");
      const targetId = tab.getAttribute("data-tab");
      document.getElementById(targetId).classList.add("active");
    });
  });
}

// 2. Star Rating Selector for Feedback Form
function setupStarRating() {
  const stars = document.querySelectorAll(".star-selector i");
  stars.forEach(star => {
    star.addEventListener("click", () => {
      const value = parseInt(star.getAttribute("data-value"));
      currentSelectedRating = value;
      updateStarsUI(value);
    });
  });
}

function updateStarsUI(rating) {
  const stars = document.querySelectorAll(".star-selector i");
  stars.forEach(star => {
    const value = parseInt(star.getAttribute("data-value"));
    if (value <= rating) {
      star.className = "fas fa-star active";
    } else {
      star.className = "far fa-star";
    }
  });
}

// 3. Modals Management (Privacy Policy & Pricing checkout simulator)
function setupModals() {
  // Pricing Checkout Modal
  const checkoutBtn = document.getElementById("pricing-checkout-btn");
  const checkoutModal = document.getElementById("checkout-modal");
  
  if (checkoutBtn && checkoutModal) {
    checkoutBtn.addEventListener("click", (e) => {
      e.preventDefault();
      checkoutModal.classList.add("active");
    });
  }

  // Privacy Policy Modal
  const privacyLinks = document.querySelectorAll(".privacy-link");
  const privacyModal = document.getElementById("privacy-modal");

  privacyLinks.forEach(link => {
    link.addEventListener("click", (e) => {
      e.preventDefault();
      privacyModal.classList.add("active");
    });
  });

  // Modal Closers
  const closers = document.querySelectorAll(".modal-close");
  closers.forEach(closer => {
    closer.addEventListener("click", () => {
      const modal = closer.closest(".modal-overlay");
      modal.classList.remove("active");
    });
  });

  // Close modal when clicking outside content
  const modals = document.querySelectorAll(".modal-overlay");
  modals.forEach(modal => {
    modal.addEventListener("click", (e) => {
      if (e.target === modal) {
        modal.classList.remove("active");
      }
    });
  });

  // Stripe/Razorpay Checkout Simulator Submit
  const checkoutForm = document.getElementById("checkout-simulator-form");
  if (checkoutForm) {
    checkoutForm.addEventListener("submit", (e) => {
      e.preventDefault();
      const cardName = document.getElementById("card-name").value;
      const submitBtn = checkoutForm.querySelector("button[type='submit']");
      
      submitBtn.innerText = "Processing Payment...";
      submitBtn.disabled = true;
      
      setTimeout(() => {
        submitBtn.innerText = "Success! Premium Unlocked";
        showAlert(`Payment of ₹99 successful! Thank you, ${cardName}!`, "success");
        setTimeout(() => {
          checkoutModal.classList.remove("active");
          submitBtn.innerText = "Unlock Premium Now";
          submitBtn.disabled = false;
          checkoutForm.reset();
        }, 1500);
      }, 2000);
    });
  }
}

// 4. Fetch and Render SaaS Reviews from Firebase Firestore
async function loadSaaSReviews() {
  const reviewsContainer = document.getElementById("reviews-list");
  if (!reviewsContainer) return;

  try {
    if (!db) {
      renderReviews(defaultReviews);
      return;
    }

    const reviewsRef = collection(db, "saas_reviews");
    let snapshot = await getDocs(query(reviewsRef, orderBy("timestamp", "desc"), limit(6)));

    // Auto-seed if database is empty
    if (snapshot.empty) {
      console.log("No reviews found in Firebase. Auto-seeding premium reviews...");
      for (const rev of defaultReviews) {
        await addDoc(reviewsRef, rev);
      }
      // Refetch
      snapshot = await getDocs(query(reviewsRef, orderBy("timestamp", "desc"), limit(6)));
    }

    const reviewsList = [];
    snapshot.forEach(doc => {
      const data = doc.data();
      // Safeguard Date
      let date = new Date();
      if (data.timestamp && typeof data.timestamp.toDate === "function") {
        date = data.timestamp.toDate();
      }
      reviewsList.push({
        name: data.name,
        role: data.role,
        rating: data.rating,
        text: data.text,
        timestamp: date
      });
    });

    renderReviews(reviewsList);
  } catch (error) {
    console.error("Error loading reviews: ", error);
    renderReviews(defaultReviews); // Fallback to premium offline reviews
  }
}

function renderReviews(reviews) {
  const reviewsContainer = document.getElementById("reviews-list");
  if (!reviewsContainer) return;
  reviewsContainer.innerHTML = "";

  reviews.forEach(rev => {
    let starsHtml = "";
    for (let i = 1; i <= 5; i++) {
      if (i <= rev.rating) {
        starsHtml += '<i class="fas fa-star"></i>';
      } else {
        starsHtml += '<i class="far fa-star"></i>';
      }
    }

    const initials = rev.name ? rev.name.split(" ").map(n => n[0]).join("").substring(0, 2).toUpperCase() : "U";

    const card = document.createElement("div");
    card.className = "review-card glass-panel";
    card.innerHTML = `
      <div>
        <div class="review-stars">
          ${starsHtml}
        </div>
        <p class="review-text">"${rev.text}"</p>
      </div>
      <div class="review-user">
        <div class="review-avatar">${initials}</div>
        <div class="review-info">
          <h4>${rev.name}</h4>
          <span>${rev.role}</span>
        </div>
      </div>
    `;
    reviewsContainer.appendChild(card);
  });
}

// 5. Contact Form Submission
// Saves to Firebase Firestore 'landing_contacts'
function setupContactForm() {
  const contactForm = document.getElementById("contact-form");
  if (!contactForm) return;

  contactForm.addEventListener("submit", async (e) => {
    e.preventDefault();

    const name = document.getElementById("contact-name").value;
    const email = document.getElementById("contact-email").value;
    const subject = document.getElementById("contact-subject").value;
    const message = document.getElementById("contact-message").value;
    const submitBtn = contactForm.querySelector("button[type='submit']");

    submitBtn.innerText = "Sending Message...";
    submitBtn.disabled = true;

    const payload = {
      name,
      email,
      subject,
      message,
      targetInbox: "ozonetech.co@gmail.com",
      timestamp: new Date()
    };

    // Save to Firebase Firestore
    if (db) {
      try {
        await addDoc(collection(db, "landing_contacts"), payload);
        console.log("Contact form entry saved to Firebase successfully.");
      } catch (err) {
        console.error("Failed to save contact form to Firebase: ", err);
      }
    }

    // Success response
    setTimeout(() => {
      showAlert(`Inquiry submitted successfully! We will contact you soon.`, "success");
      submitBtn.innerText = "Send Message";
      submitBtn.disabled = false;
      contactForm.reset();
    }, 1000);
  });
}

// 6. Feedback & Star Queries Submission
// Saves to Firebase Firestore 'landing_feedback' AND appends to reviews dynamically!
function setupFeedbackForm() {
  const feedbackForm = document.getElementById("feedback-form");
  if (!feedbackForm) return;

  feedbackForm.addEventListener("submit", async (e) => {
    e.preventDefault();

    const name = document.getElementById("feedback-name").value;
    const email = document.getElementById("feedback-email").value;
    const text = document.getElementById("feedback-comment").value;
    const rating = currentSelectedRating;
    const submitBtn = feedbackForm.querySelector("button[type='submit']");

    submitBtn.innerText = "Submitting Review...";
    submitBtn.disabled = true;

    const newReview = {
      name,
      email,
      rating,
      text,
      role: "Verified Ozonetech User",
      timestamp: new Date()
    };

    // Save to Firebase Firestore
    if (db) {
      try {
        await addDoc(collection(db, "saas_reviews"), newReview);
        console.log("Feedback saved to Firebase saas_reviews collection.");
      } catch (err) {
        console.error("Failed to save feedback to Firebase: ", err);
      }
    }

    setTimeout(() => {
      showAlert("Thank you! Your feedback has been published.", "success");
      submitBtn.innerText = "Submit Review";
      submitBtn.disabled = false;
      feedbackForm.reset();
      
      // Reset stars to 5
      currentSelectedRating = 5;
      updateStarsUI(5);

      // Reload reviews to show the new one instantly
      loadSaaSReviews();
    }, 1000);
  });
}

// 7. Dynamic Flutter Bootstrapper
// Transitions from beautiful static HTML page into the full Flutter compiled engine when logging in
function setupFlutterBootstrapper() {
  const loginTriggers = document.querySelectorAll(".trigger-flutter-boot");
  const loadingOverlay = document.getElementById("flutter-loading-overlay");

  loginTriggers.forEach(trigger => {
    trigger.addEventListener("click", (e) => {
      e.preventDefault();
      
      // Activate loading spinner screen
      loadingOverlay.classList.add("active");
      
      console.log("Initializing dynamic Flutter Web Bootstrap sequence...");

      // Start bootstrapping Flutter Web
      if (window.flutterConfiguration || document.querySelector("script[src='flutter_bootstrap.js']")) {
        console.log("Flutter already bootstrapped or booting.");
        document.querySelector('header').style.display = 'none';
        document.querySelector('main').style.display = 'none';
        document.querySelector('footer').style.display = 'none';
        document.querySelector('.bg-glows').style.display = 'none';
        setTimeout(() => {
          loadingOverlay.classList.remove("active");
        }, 500);
        return;
      }

      // Dynamically load the flutter bootstrap script
      const script = document.createElement("script");
      script.src = "flutter_bootstrap.js";
      script.async = true;
      
      script.onload = () => {
        console.log("Flutter Bootstrap JS loaded successfully!");
        
        document.querySelector('header').style.display = 'none';
        document.querySelector('main').style.display = 'none';
        document.querySelector('footer').style.display = 'none';
        document.querySelector('.bg-glows').style.display = 'none';

        // Standard Flutter builds will automatically clean the loading overlay once canvas is ready.
        // We set a failsafe timer to remove our loading screen if Flutter boots or runs into a delay
        setTimeout(() => {
          loadingOverlay.classList.remove("active");
        }, 12000); // 12 seconds backup failsafe
      };

      script.onerror = (err) => {
        console.error("Failed to load flutter_bootstrap.js. Standard compilation is required: ", err);
        showAlert("Flutter Web App is not pre-compiled! Deploy to see active app console.", "error");
        setTimeout(() => {
          loadingOverlay.classList.remove("active");
        }, 1500);
      };

      document.body.appendChild(script);
    });
  });
}

// 8. Apply Dynamic SEO Settings from Firestore
async function applyDynamicSEO() {
  if (!db) return;
  try {
    const seoRef = doc(db, "system_settings", "landing_seo");
    const seoSnap = await getDoc(seoRef);
    if (seoSnap.exists()) {
      const data = seoSnap.data();
      
      if (data.pageTitle) {
        document.title = data.pageTitle;
        updateMetaTag('property', 'og:title', data.pageTitle);
        updateMetaTag('name', 'twitter:title', data.pageTitle);
      }
      if (data.metaDescription) {
        updateMetaTag('name', 'description', data.metaDescription);
        updateMetaTag('property', 'og:description', data.metaDescription);
        updateMetaTag('name', 'twitter:description', data.metaDescription);
      }
      if (data.metaKeywords) {
        updateMetaTag('name', 'keywords', data.metaKeywords);
      }
      if (data.ogImageUrl) {
        updateMetaTag('property', 'og:image', data.ogImageUrl);
        updateMetaTag('name', 'twitter:image', data.ogImageUrl);
      }
      console.log("Dynamic SEO settings applied successfully.");
    }
  } catch (err) {
    console.error("Failed to load dynamic SEO settings:", err);
  }
}

function updateMetaTag(attribute, attributeValue, content) {
  let element = document.querySelector(`meta[${attribute}="${attributeValue}"]`);
  if (!element) {
    element = document.createElement('meta');
    element.setAttribute(attribute, attributeValue);
    document.head.appendChild(element);
  }
  element.setAttribute('content', content);
}
