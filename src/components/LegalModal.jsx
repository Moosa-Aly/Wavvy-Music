import { Fragment, useState, useEffect, useRef } from 'react';
import { createPortal } from 'react-dom';
import './LegalModal.css';

const LegalModal = ({ isOpen, onClose, title, children, showAcceptCheckbox }) => {
  const [hasScrolledToEnd, setHasScrolledToEnd] = useState(false);
  const [isAccepted, setIsAccepted] = useState(false);
  const bodyRef = useRef(null);

  useEffect(() => {
    if (!isOpen) {
      setHasScrolledToEnd(false);
      setIsAccepted(false);
      return;
    }

    const handleScroll = () => {
      if (bodyRef.current) {
        const { scrollTop, scrollHeight, clientHeight } = bodyRef.current;
        const scrollPercentage = (scrollTop + clientHeight) / scrollHeight;
        if (scrollPercentage >= 0.95) {
          setHasScrolledToEnd(true);
        }
      }
    };

    const bodyElement = bodyRef.current;
    if (bodyElement) {
      bodyElement.addEventListener('scroll', handleScroll);
      handleScroll(); // Check initial state
    }

    return () => {
      if (bodyElement) {
        bodyElement.removeEventListener('scroll', handleScroll);
      }
    };
  }, [isOpen]);

  const handleAccept = () => {
    setIsAccepted(true);
    setTimeout(() => {
      onClose();
    }, 300);
  };

  if (!isOpen) return null;

  return createPortal(
    <div className="legal-modal-overlay" onClick={onClose}>
      <div className="legal-modal-content" onClick={(e) => e.stopPropagation()}>
        <div className="legal-modal-header">
          <h2>{title}</h2>
          {!showAcceptCheckbox && (
            <button type="button" onClick={onClose} aria-label="Close modal">
              <span className="material-symbols-outlined">close</span>
            </button>
          )}
        </div>
        <div className="legal-modal-body" ref={bodyRef}>
          {children}
        </div>
        {showAcceptCheckbox && (
          <div className={`legal-modal-footer ${hasScrolledToEnd ? 'visible' : ''}`}>
            <label className="legal-accept-checkbox">
              <input
                type="checkbox"
                checked={isAccepted}
                onChange={(e) => {
                  if (e.target.checked && hasScrolledToEnd) {
                    handleAccept();
                  }
                }}
                disabled={!hasScrolledToEnd}
              />
              <span className="checkbox-custom">
                <span className="material-symbols-outlined">check</span>
              </span>
              <span>I have read and agree to the {title}</span>
            </label>
          </div>
        )}
      </div>
    </div>,
    document.body
  );
};

export const TermsAndConditions = ({ isOpen, onClose }) => (
  <LegalModal isOpen={isOpen} onClose={onClose} title="Terms and Conditions" showAcceptCheckbox={true}>
    <div className="legal-text">
      <div className="legal-document">
        <h3>Table of Contents</h3>
        <ol>
          <li><a href="#acceptance">Acceptance of Terms</a></li>
          <li><a href="#license">Use License</a></li>
          <li><a href="#account">Account Responsibilities</a></li>
          <li><a href="#content">User Content</a></li>
          <li><a href="#intellectual">Intellectual Property</a></li>
          <li><a href="#privacy">Privacy Policy</a></li>
          <li><a href="#disclaimer">Disclaimer</a></li>
          <li><a href="#limitation">Limitation of Liability</a></li>
          <li><a href="#termination">Termination</a></li>
          <li><a href="#governing">Governing Law</a></li>
          <li><a href="#revisions">Revisions</a></li>
        </ol>

        <h3 id="acceptance">1. Acceptance of Terms</h3>
        <p>By accessing and using Wavvy ("the Service"), you accept and agree to be bound by the terms and provision of this agreement. If you do not agree to abide by these terms, please do not use this Service.</p>
        <p>These Terms and Conditions apply to all users of the Service, including without limitation users who are browsers, vendors, customers, merchants, and/ or contributors of content.</p>

        <h3 id="license">2. Use License</h3>
        <p>Permission is granted to temporarily download one copy of the materials on Wavvy for personal, non-commercial transitory viewing only. This is the grant of a license, not a transfer of title, and under this license you may not:</p>
        <ul>
          <li>modify or copy the materials</li>
          <li>use the materials for any commercial purpose or for any public display</li>
          <li>attempt to reverse engineer any software contained on Wavvy</li>
          <li>remove any copyright or other proprietary notations from the materials</li>
          <li>transfer the materials to another person or "mirror" the materials on any other server</li>
        </ul>
        <p>This license shall automatically terminate if you violate any of these restrictions and may be terminated by Wavvy at any time.</p>

        <h3 id="account">3. Account Responsibilities</h3>
        <p>You are responsible for maintaining the confidentiality of your account and password and for restricting access to your account. You agree to accept responsibility for all activities that occur under your account or password.</p>
        <p>You must notify us immediately upon becoming aware of any breach of security or unauthorized use of your account.</p>
        <p>You must be 13 years or older to use this Service. By using this Service, you represent that you are at least 13 years of age.</p>

        <h3 id="content">4. User Content</h3>
        <p>You retain ownership of any content you submit, post, or display on or through Wavvy. By submitting content, you grant Wavvy a worldwide, non-exclusive, royalty-free license to use, reproduce, modify, and display such content in connection with the Service.</p>
        <p>You represent and warrant that you own or have the necessary licenses, rights, consents, and permissions to use and authorize Wavvy to use all patent, trademark, trade secret, copyright, and other proprietary rights in and to any content you submit.</p>
        <p>You agree not to upload, post, or transmit any content that is unlawful, harmful, threatening, abusive, harassing, tortious, defamatory, vulgar, obscene, libelous, or invasive of another's privacy.</p>

        <h3 id="intellectual">5. Intellectual Property</h3>
        <p>All materials on Wavvy, including but not limited to text, graphics, logos, images, and software, are the property of Wavvy or its content suppliers and are protected by international copyright laws.</p>
        <p>The compilation of all content on this site is the exclusive property of Wavvy and is protected by international copyright laws.</p>
        <p>All software used on this site is the property of Wavvy or its software suppliers and is protected by international copyright laws.</p>

        <h3 id="privacy">6. Privacy Policy</h3>
        <p>Your privacy is important to us. Our Privacy Policy, which also governs the Service and informs users of our data collection practices, can be found separately within the Service. By using Wavvy, you agree to be bound by our Privacy Policy.</p>
        <p>We collect certain information about you when you use the Service. Please review our Privacy Policy, which also governs the Service and describes how we collect, use, and protect your data.</p>

        <h3 id="disclaimer">7. Disclaimer</h3>
        <p>The materials on Wavvy are provided on an 'as is' basis. Wavvy makes no warranties, expressed or implied, and hereby disclaims and negates all other warranties including, without limitation, implied warranties or conditions of merchantability, fitness for a particular purpose, or non-infringement of intellectual property or other violation of rights.</p>
        <p>Further, Wavvy does not warrant or make any representations concerning the accuracy, likely results, or reliability of the use of the materials on its website or otherwise relating to such materials or on any sites linked to this site.</p>

        <h3 id="limitation">8. Limitation of Liability</h3>
        <p>In no event shall Wavvy or its suppliers be liable for any damages (including, without limitation, damages for loss of data or profit, or due to business interruption) arising out of the use or inability to use the materials on Wavvy, even if Wavvy or a Wavvy authorized representative has been notified orally or in writing of the possibility of such damage.</p>
        <p>Because some jurisdictions do not allow limitations on implied warranties, or limitations of liability for consequential or incidental damages, these limitations may not apply to you.</p>

        <h3 id="termination">9. Termination</h3>
        <p>Wavvy may terminate your access to the Service, without cause, at any time, effective immediately. If you wish to terminate your account, you may simply discontinue using the Service.</p>
        <p>All provisions of the Terms and Conditions which by their nature should survive termination shall survive, including ownership provisions, warranty disclaimers, indemnity, and limitations of liability.</p>

        <h3 id="governing">10. Governing Law</h3>
        <p>These Terms and Conditions and any separate agreements whereby we provide you Services shall be governed by and construed in accordance with the laws of the jurisdiction in which Wavvy is registered.</p>
        <p>Any disputes arising under these Terms and Conditions shall be subject to the exclusive jurisdiction of the courts of the jurisdiction in which Wavvy is registered.</p>

        <h3 id="revisions">11. Revisions</h3>
        <p>Wavvy may revise these terms of service at any time without notice. By using this Web site, you are agreeing to be bound by the then current version of these Terms and Conditions.</p>
        <p>We reserve the right to modify these terms at any time. All changes are effective immediately when we post them. Your continued use of the Service following the posting of revised Terms and Conditions means that you accept and agree to the changes.</p>

        <p className="legal-effective-date"><strong>Effective Date:</strong> January 1, 2024</p>
      </div>
    </div>
  </LegalModal>
);

export const PrivacyPolicy = ({ isOpen, onClose }) => (
  <LegalModal isOpen={isOpen} onClose={onClose} title="Privacy Policy" showAcceptCheckbox={true}>
    <div className="legal-text">
      <div className="legal-document">
        <h3>Table of Contents</h3>
        <ol>
          <li><a href="#introduction">Introduction</a></li>
          <li><a href="#collection">Information We Collect</a></li>
          <li><a href="#usage">How We Use Your Information</a></li>
          <li><a href="#sharing">Information Sharing</a></li>
          <li><a href="#security">Data Security</a></li>
          <li><a href="#rights">Your Rights</a></li>
          <li><a href="#cookies">Cookies and Tracking</a></li>
          <li><a href="#third-party">Third-Party Services</a></li>
          <li><a href="#children">Children's Privacy</a></li>
          <li><a href="#international">International Data Transfers</a></li>
          <li><a href="#changes">Changes to This Policy</a></li>
          <li><a href="#contact">Contact Us</a></li>
        </ol>

        <h3 id="introduction">1. Introduction</h3>
        <p>Wavvy ("we," "our," or "us") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our music streaming application.</p>
        <p>Please read this Privacy Policy carefully. If you do not agree with the terms of this Privacy Policy, please do not access the Service.</p>
        <p>We reserve the right to update this Privacy Policy at any time. The updated version will be indicated by a revised "Last Updated" date.</p>

        <h3 id="collection">2. Information We Collect</h3>
        <p>We collect information you provide directly to us, including:</p>
        <ul>
          <li><strong>Account Information:</strong> Name, email address, profile photo, bio, and other information you provide when creating an account</li>
          <li><strong>Music Library:</strong> Information about your local music files, including file names, metadata, and storage locations</li>
          <li><strong>Listening Activity:</strong> Tracks you play, playlists you create, listening history, and preferences</li>
          <li><strong>Cloud Storage:</strong> Google Drive connection information and storage usage data</li>
          <li><strong>Device Information:</strong> Browser type, operating system, device type, and unique device identifiers</li>
          <li><strong>Usage Data:</strong> How you interact with the Service, features you use, and performance data</li>
        </ul>

        <h3 id="usage">3. How We Use Your Information</h3>
        <p>We use the information we collect to:</p>
        <ul>
          <li>Provide, maintain, and improve our music streaming services</li>
          <li>Process transactions and send you technical notices and support messages</li>
          <li>Respond to your comments, questions, and customer service requests</li>
          <li>Monitor and analyze trends, usage, and activities in connection with our Service</li>
          <li>Personalize your experience and deliver content and product offerings relevant to your interests</li>
          <li>Sync your music library across devices via cloud storage</li>
          <li>Detect, prevent, and address technical issues and fraud</li>
          <li>Comply with legal obligations and enforce our terms and conditions</li>
        </ul>

        <h3 id="sharing">4. Information Sharing</h3>
        <p>We do not sell your personal information. We may share your information with third parties only in specific circumstances:</p>
        <ul>
          <li><strong>Service Providers:</strong> With trusted third parties who assist us in operating our Service, conducting our business, or servicing you, subject to strict confidentiality obligations</li>
          <li><strong>Cloud Storage:</strong> With Google Drive when you connect your account to enable cloud sync features</li>
          <li><strong>Legal Requirements:</strong> When required by law, court order, or government authority</li>
          <li><strong>Business Transfers:</strong> In connection with any merger, sale of company assets, financing, or acquisition of all or a portion of our business</li>
          <li><strong>With Your Consent:</strong> When you have given us specific permission to share your information</li>
        </ul>
        <p>We may also share aggregated, de-identified information that cannot reasonably be used to identify you.</p>

        <h3 id="security">5. Data Security</h3>
        <p>We implement appropriate technical and organizational measures to protect your personal information against unauthorized or unlawful processing, accidental loss, destruction, or damage. These measures include:</p>
        <ul>
          <li>Encryption of data in transit and at rest</li>
          <li>Secure authentication and access controls</li>
          <li>Regular security assessments and updates</li>
          <li>Employee training on data protection practices</li>
        </ul>
        <p>However, no method of transmission over the internet or electronic storage is 100% secure. While we strive to use commercially acceptable means to protect your personal information, we cannot guarantee its absolute security.</p>

        <h3 id="rights">6. Your Rights</h3>
        <p>Depending on your location, you may have the following rights regarding your personal information:</p>
        <ul>
          <li><strong>Access:</strong> Request a copy of the personal information we hold about you</li>
          <li><strong>Correction:</strong> Request correction of any inaccurate or incomplete information</li>
          <li><strong>Deletion:</strong> Request deletion of your personal information, subject to certain legal exceptions</li>
          <li><strong>Portability:</strong> Request transfer of your data to another service provider</li>
          <li><strong>Objection:</strong> Object to processing of your personal information</li>
          <li><strong>Restriction:</strong> Request restriction of processing of your personal information</li>
          <li><strong>Withdraw Consent:</strong> Withdraw consent at any time where we rely on consent for processing</li>
        </ul>
        <p>To exercise these rights, please contact us using the information provided in the Contact section below.</p>

        <h3 id="cookies">7. Cookies and Tracking</h3>
        <p>We use cookies and similar tracking technologies to track activity on our Service and hold certain information. Cookies are files with small amounts of data which may include an anonymous unique identifier.</p>
        <p>You can instruct your browser to refuse all cookies or to indicate when a cookie is being sent. However, if you do not accept cookies, you may not be able to use some portions of our Service.</p>
        <p>Types of cookies we use:</p>
        <ul>
          <li><strong>Essential Cookies:</strong> Required for the Service to function properly</li>
          <li><strong>Performance Cookies:</strong> Help us understand how the Service is being used</li>
          <li><strong>Functionality Cookies:</strong> Remember your preferences and settings</li>
        </ul>

        <h3 id="third-party">8. Third-Party Services</h3>
        <p>Our Service may contain links to third-party websites or services. When you click on these links, you may be directed to third-party websites. We have no control over and assume no responsibility for the content, privacy policies, or practices of any third-party websites or services.</p>
        <p>We integrate with the following third-party services:</p>
        <ul>
          <li><strong>Google Drive:</strong> For cloud storage and sync functionality</li>
          <li><strong>Google Authentication:</strong> For user account authentication</li>
        </ul>
        <p>Your use of these third-party services is governed by their respective privacy policies.</p>

        <h3 id="children">9. Children's Privacy</h3>
        <p>Our Service is not intended for children under the age of 13. We do not knowingly collect personally identifiable information from children under 13. If you are a parent or guardian and you believe your child has provided us with personal information, please contact us.</p>
        <p>If we become aware that we have collected personal information from a child under 13 without verification of parental consent, we take steps to remove that information from our servers.</p>

        <h3 id="international">10. International Data Transfers</h3>
        <p>Your information may be transferred to and maintained on computers located outside of your state, province, country, or other governmental jurisdiction where data protection laws may differ.</p>
        <p>Your consent to this Privacy Policy followed by your submission of such information represents your agreement to that transfer.</p>

        <h3 id="changes">11. Changes to This Policy</h3>
        <p>We may update this Privacy Policy from time to time. The updated version will be indicated by a revised "Last Updated" date and the updated version will be effective as soon as it is accessible.</p>
        <p>We encourage you to review this Privacy Policy frequently to stay informed of how we are protecting your information.</p>

        <h3 id="contact">12. Contact Us</h3>
        <p>If you have any questions about this Privacy Policy, please contact us:</p>
        <ul>
          <li><strong>Email:</strong> privacy@wavvy.app</li>
          <li><strong>Website:</strong> https://wavvy.app</li>
        </ul>

        <p className="legal-effective-date"><strong>Last Updated:</strong> January 1, 2024</p>
      </div>
    </div>
  </LegalModal>
);

export const ReportIssue = ({ isOpen, onClose }) => (
  <LegalModal isOpen={isOpen} onClose={onClose} title="Report an Issue" showAcceptCheckbox={false}>
    <div className="legal-text">
      <p>Found a bug or have a suggestion? We'd love to hear from you!</p>
      
      <div className="report-issue-options">
        <a href="https://github.com/wavvy/app/issues" target="_blank" rel="noopener noreferrer" className="report-issue-button">
          <span className="material-symbols-outlined">bug_report</span>
          <div>
            <strong>Report on GitHub</strong>
            <small>Open an issue on our GitHub repository</small>
          </div>
        </a>
        
        <a href="mailto:support@wavvy.app" className="report-issue-button">
          <span className="material-symbols-outlined">email</span>
          <div>
            <strong>Email Support</strong>
            <small>Send us an email directly</small>
          </div>
        </a>
      </div>
      
      <p className="report-issue-note">
        Please include as much detail as possible about the issue you're experiencing, including steps to reproduce it.
      </p>
    </div>
  </LegalModal>
);
