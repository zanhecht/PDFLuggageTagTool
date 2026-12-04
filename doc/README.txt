===============================================================
PDF Luggage Tag Tool v3.0 - Created 11/13/2026 by ahecht
http://www3.zansstuff.com/luggage-tags
===============================================================

In 2012, Royal Caribbean International stopped mailing out luggage tags, and instead provided a page in the electronic PDF cruise documents that could be folded, stapled, and taped to create a do-it-yourself luggage tag. This Windows program provides a few useful functions for dealing with the PDF luggage tags.

I am not a programmer, so this program is a bit rough around the edges. Please feel free to post any issues, questions, or comments in the form at http://www3.zansstuff.com/luggage-tags#comments or at https://github.com/zanhecht/PDFLuggageTagTool/issues

===============================================================
Functions
===============================================================

Create 4-Tag Page
========================
Many people, uncomfortable with the durability or hassle of taped and stapled luggage tags began cutting out the tags instead of folding, and either laminating them, sandwiching them in clear packing tape, or inserting them into vinyl bookmark holders or vinyl cruise tag holders from places like Favors By Serendipity or the Cruise Critic Cruise Store. Others would print them on full-sheet ink-jet or laser printer labels.

If the tags are going to be cut out, using an entire piece of paper (or an entire full-sheet label) for each tag seemed like a waste. Therefore, the "Create 4-Tag Page" tab will extract the luggage tags from the Cruise Documents PDF and create a new PDF that has four tags on a single page. It also gives you the option of inserting a name into the "Guest Name" area of the tag so that you don't have to write it in by hand.

Add Name to Single Tag
========================
Although the luggage tags include a line for "Guest Name", Royal Caribbean leaves this blank for you to fill in with a pen after printing. The "Add Name to Single Tag" tab will insert the name of your choice onto the luggage tag, but leave the tag otherwise untouched and ready for folding, stapling, and taping. For multiple people, you can change the name and hit "Generate" again and it will save a new version with a new name.

Additional PDF Utilities
========================
This tab has a few useful tools for manipulating existing PDF files, including adding a 1/4" margin around the edge of a page, converting a 1-page PDF into a 2-page PDF with two identical pages, converting a PDF into an image file, and extracting a single page from a multi-page PDF.

===============================================================
Instructions
===============================================================

Step 1
========================
If you do not already have your cruise documents or luggage tags in PDF form, download them to your computer.

The cruise documents are different from your SetSail pass, and are usually not available from the Royal Caribbean web site until 40-49 days before your cruise. The first page of the document should say "GUEST TICKET BOOKLET". If it says "SetSail" on the top, you do not have the correct document. If you do not already have your cruise documents, go to https://secure.royalcaribbean.com/edocs/displayBookingSelection.do and enter your information. If you're within 40-49 days of your cruise you should be able to download your Cruise Documents.

The Luggage Tag PDF can be downloaded after completing online check-in at royalcaribbean.com if you're within 40-49 days before your cruise.  If you do not already have this document, go to https://secure.royalcaribbean.com/beforeyouboard/boardingDocuments.do and enter your information on the right of the page to begin. Once you have finished on-line check in, if you're within 40-49 days of your cruise, you should see a ''PRINT PAPER LUGGAGE TAG'' button. Click it to download your luggage tags.

Step 2
========================
Download and run the Luggage Tag Rearranger installation file from the http://www3.zansstuff.com/luggage-tags

This will extract the necessary files to a folder on your computer. To make it easy to find, the installation folder will by default create a folder called "LuggageTags" on your computer's desktop. It is recommended that you place your cruise documents PDF in this folder.

Step 3
========================
When the installation is finished, the program will automatically begin running. Follow the instructions to create your combined luggage tag PDF. To run the program again later, go to the folder you chose in Step 2 and double-click on the "Double-Click HERE to Begin!" shortcut.

===============================================================
System Requirements
===============================================================

The Luggage Tag Rearranger has only been personally tested on Windows 10, but should work on Windows 7 SP1 or newer with PowerShell 3.0 or newer installed. You will also need a PDF reader such as Adobe Reader to view the files you create.

It should work on Mac OS X Sierra or newer with the latest version of Parallels Desktop (http://www.parallels.com/products/desktop) installed, but this is untested.

===============================================================
Disclaimer
===============================================================

This program is free software; you can redistribute it and/or modify it under the terms of the GNU General Public License (GPL) as published by the Free Software Foundation; either version 2 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more details.

The constituent programs included herein are distributed under the GPL or similar open licenses. Please see the included doc folder for more information.

Royal Caribbean International® and Royal Caribbean® are trademarks of Royal Caribbean Cruises Ltd. or its subsidiaries. This program is in no way affiliated with nor endorsed by Royal Caribbean International or Royal Caribbean Cruises Ltd.

===============================================================
Version History
===============================================================

1.0: Initial Public Release. Added "Open..." dialog box to choose input file instead of typing in name manually.
1.1: Replaced all DOS data entry with dialog boxes for PDF Rearranger.
1.2: Replaced all DOS data entry with dialog boxes for PDF Utilities.
1.3: Replaced "Open..." dialog box with "Save As..." dialog box when choosing output file name (thanks Horst!)
1.4: Bug fixes
2.0: Added ability to just add name to tags without rearranging. Misc bug fixes.
2.1: Improved workflow of PDF utilities. Misc bug fixes.
2.2: Removed unnecessary files from installation.
2.3: Renamed to PDF Luggage Tag Tool.
2.4: Changed default output file names.
2.5: Updated for new luggage tag PDFs and added download buttons.
2.6: Sped up luggage tag generation.
3.0: Rewrote in PowerShell to consolidate into single dialog box. Support new (November 2026) luggage tag format.