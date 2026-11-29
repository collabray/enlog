# EngLog: an engineer's logbook (version 2)

EngLog is a free, simple logbook for graduate engineers. Write down what you did each day, attach photos of your calculations and drawings, link each entry to the competencies it proves, and export it as a document for your supervisor and for the Engineers Board of Kenya (EBK).

It works in any browser on a phone or laptop, can be installed like an app, and works without an internet connection.

> EngLog is a personal record-keeping tool, not an official EBK form. Ask EBK and your supervisor what format they require, and check the current registration rules at [ebk.go.ke](https://ebk.go.ke).

## What it does

**Five ways to write an entry**

| Type | Use it for |
|---|---|
| **Quick** | An ordinary day. Start from a template (site visit, inspection, test, meeting, safety talk, report, training, design work) or just type. |
| **STAR-E** | A task worth showing a panel: Situation, Task, Action, Result, Evaluation. |
| **Reflection** | A mistake or hard lesson: What? So what? Now what? |
| **Calculation** | Purpose, inputs and assumptions, method and standards, result, how you checked it. Attach a photo of your actual working. |
| **Design** | Requirement, concept, key decisions and why, standards used, drawing number and revision. Attach a sketch or screenshot. |

**Evidence instead of typing**

- **Take photo** opens the camera on a phone: snap a handwritten calculation, a sketch, a whiteboard or the machine on site.
- **Add files** attaches PDFs, Excel sheets, screenshots and other documents (up to 12 per entry, 15 MB each).
- Photos are shrunk to a sensible size (2000 pixels on the long side) so they do not fill your phone.
- **Files kept elsewhere** is a reference card for CAD files and big documents: file name, revision, software, and a link or folder path. Attach a screenshot or PDF of the drawing next to it.
- **Voice dictation:** a microphone button beside each box (in browsers that support it, such as Chrome on Android and laptop). It usually needs an internet connection.

**Keeping on track**

- **Competency tags** on every entry, from a list you can edit in Settings.
- **Weekly review** on the Add page: pick a quick note and develop it into a STAR-E entry. It replaces the note, so hours are not counted twice.
- **Progress** page: three-year timeline, hours per month, streak, evidence counts and the competencies that still have no evidence.
- **Logbook** page: search (including file and reference names), filters, editing, and a "reviewed with supervisor" tick for each month. Tap a photo to view it full size.

**Export**

- **Word file (.docx):** a real Word document with a summary, competency coverage, monthly tables, your photos embedded, and a supervisor signature line after each month.
- **PDF:** use "Print or save as PDF".
- **CSV:** for Excel.
- **Backup and import:** move your logbook, with photos and files, between your phone and laptop.

## Try it on your computer

1. Unzip the download.
2. Double-click `index.html` to open it in Chrome, Edge or Firefox.

That is enough to use it. Installing as an app and working offline need the app to be hosted (see below).

## Put it online with GitHub Pages (free)

1. Create a GitHub account and make a new repository, for example `englog`. Make it **Public** (free GitHub Pages needs this).
2. Click **Add file > Upload files**, drag in everything from the unzipped folder (including the `icons` folder), and click **Commit changes**.
3. Open the repository's **Settings > Pages**. Under **Build and deployment**, choose **Deploy from a branch**, pick the `main` branch and the `/ (root)` folder, and click **Save**.
4. Wait a minute or two. Your app will be at `https://YOUR-USERNAME.github.io/englog/`.

Open that link on your phone and laptop. When you upload a new version later, upload the files again and choose to replace the old ones.

## Install on your phone

- **Android (Chrome):** open the menu and choose **Install app** or **Add to Home screen**.
- **iPhone (Safari):** tap **Share**, then **Add to Home Screen**.
- **Laptop (Chrome or Edge):** click the install icon in the address bar.

## Using it on your phone and your laptop

Your entries and files are stored **only in the browser on the device you use**. They are private, but they do not sync by themselves.

To move between devices:

1. On the first device, go to **Export > Download backup** (leave "Include photos and files" ticked).
2. Send the file to your other device (email, WhatsApp, Google Drive).
3. On the other device, go to **Export > Import backup**.

Importing merges entries, so older copies never overwrite newer ones. Deleted entries are not removed by an import.

**Back up at least once a month.** If you clear your browser data or lose your phone, a backup is the only way to get your logbook back. EngLog reminds you after 30 days. In **Settings** you can see how much space you use and ask the browser to protect your data from automatic clean-up.

If your photos make the backup too big (over 200 MB), untick "Include photos and files" and keep the original photos separately.

## Privacy and confidentiality

Nothing leaves your device. There are no accounts, no servers and no tracking. Dictation is the one exception: your browser sends your voice to its own speech service.

Engineering work is often confidential. Keep client names, prices and sensitive details out of your entries, and only attach drawings, calculations or photos that your employer allows you to keep copies of. For CAD files, use a reference card rather than a copy.

## Limits to know about

- No automatic sync between devices yet (use backup and import).
- Photos, files and entries live in this browser. Clearing the browser's site data erases them, so keep backups.
- The "Reviewed with supervisor" tick is your own note. It is not a digital signature. Your supervisor still signs the exported pages.
- Only JPEG and PNG photos are embedded in the Word file. Other files are listed by name.
- Check the exported document with your supervisor and EBK before you rely on its layout.

## Customising

- **Colour theme:** Settings > Colour theme. Choose Blueprint (grid paper, follows your device's light or dark mode), Clean teal, Forest, Indigo or Graphite (dark). Your choice is remembered on that device.
- **Competency list:** Settings > Competency list. Replace the defaults with the exact list from your supervisor or EBK.
- **Your own colours:** everything is in `index.html`. Each theme is a short block of colours near the top of the `<style>` block.

## Files

| File | Purpose |
|---|---|
| `index.html` | The whole app |
| `sw.js` | Lets the app open without internet |
| `manifest.webmanifest` | Lets you install the app |
| `icons/` | App icons |

## Ideas for later versions

- Sign-in and automatic sync between phone and laptop
- Supervisor view with online approval of each month
- Daily reminders
- Competency list matched to EBK's official list

## Licence

Add a licence from your repository's **Add file > Create new file** menu by naming the file `LICENSE` and choosing a template (MIT is a common choice).
