# Import the starter source tree

The complete initial Objective-C/UIKit source tree is provided in the TextNow-Classic-Starter.zip artifact from the project setup conversation. It contains the app sources, Theos package files, Docker build image, CI workflow, and scripts.

After downloading the ZIP, run these commands from the directory containing it:

```sh
unzip -q TextNow-Classic-Starter.zip
git clone https://github.com/Gabe284/TextNow-Classic.git
rsync -av textnow-classic/ TextNow-Classic/
cd TextNow-Classic
git add -A
git status --short
git commit -m "Import ARMv7 Objective-C starter application"
git push origin main
```

The rsync command includes hidden project files, including .github/ and .gitignore/. Do not overwrite the repository's .git directory.

Do not copy credentials, live session cookies, provisioning profiles, private signing keys, or personal message/contact data into the repository.

The remote repository currently contains its project README, license, roadmap, API compatibility notes, and this import guide. The full app source tree is still pending this import. Once it is pushed, GitHub Actions can start testing the ARMv7 Theos build.
