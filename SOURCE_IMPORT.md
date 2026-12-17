# Import the starter source tree

The complete initial Objective-C/UIKit source tree is provided in the TextNow-Classic-Starter.zip artifact from the project setup conversation. It contains the app sources, Theos package files, Docker build image, CI workflow, and scripts.

To import it into this repository:

1. Download the starter ZIP from the conversation.
2. Clone this repository:
   git clone https://github.com/Gabe284/TextNow-Classic.git
3. Extract the archive. It contains a top-level textnow-classic/ directory.
4. Copy the contents of that directory into the cloned repository root (including hidden files such as .github/ and .gitignore/).
5. Review the diff, then commit and push:

    git add -A
    git status --short
    git commit -m "Import ARMv7 Objective-C starter application"
    git push origin main

Do not copy credentials, live session cookies, provisioning profiles, private signing keys, or personal message/contact data into the repository.

The repository currently contains its project README, license, roadmap, compatibility notes, and this import guide. The app source tree is not yet expanded into the remote repository; this guide records the remaining import step accurately.
