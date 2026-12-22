# Where do we get Thai books?

Spike for [YEY-89](https://linear.app/filloft/issue/YEY-89), run on 2026-12-22.

## Answer

**Keep Google Books, drop Open Library, and expect to supply many Thai covers ourselves.** On a list of 50 current Thai books:

- Google Books knew **26** of them by ISBN, but had a cover for only **4**.
- Searching by title as well finds the same book's cover on another Thai edition, usually the e-book, for **8 more**. That makes **12 of 50**. Two more are sold as two-volume sets and only have a cover per volume, so 14 if volume 1's cover is good enough.
- Open Library knew **none** of them.
- No bookstore affiliate programme we could read about offers a book catalogue with cover rights.

So a scanned Thai book is often recognised and rarely has a cover. The quickest gain is to borrow the cover from another edition. The lasting fix is a photo by the user, then a shared catalogue after M5.

This is a recommendation. It still needs the owner's agreement.

## Results by kind of book

| Kind | Books | Google: this ISBN | Google: any Thai edition | Cover on this ISBN | Cover with title search | Page count | Height | Open Library |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Thai fiction | 13 | 7 | 12 | 0 | 4 (6 with volume 1) | 4 | 4 | 0 |
| Thai non-fiction | 12 | 5 | 6 | 2 | 3 | 5 | 5 | 0 |
| Translated | 13 | 10 | 13 | 0 | 3 | 1 | 2 | 0 |
| Manga and light novels | 12 | 4 | 4 | 2 | 2 | 2 | 0 | 0 |
| **All** | 50 | 26 | 35 | 4 | 12 (14 with volume 1) | 12 | 11 | 0 |

- **Manga is weakest.** Google knew 4 of 12, and both covers came from one publisher, Vibulkij.
- **The covers we got are good.** All 14 were checked by eye and are Thai covers. The largest version of each is 1440 to 1764 px wide, plenty for the app. One, การเมืองไทยสมัยพระเจ้ากรุงธนบุรี, is from the 2004 edition, so it may not match the copy in hand.
- **Covers on the exact ISBN depend on the publisher.** All four come from Matichon and Vibulkij, which have 8 books here. The other ten publishers have 42 books and no cover on the ISBN.
- **Page counts are usable.** 12 of 50 had one, within 11 pages of the publisher's figure where we could compare.
- **Sizes barely exist.** 11 of 50 had a height. None had a width or a thickness, so the size chips and the page-count guess (YEY-88) stay the normal case for Thai books.

## What we learned about Google Books

1. **The language filter has almost no effect.** With `langRestrict=th` and `country=TH`, all 50 ISBN lookups returned the same books as without them. Title searches changed by a few books in 5 of 50, our book kept its rank every time, and 110 of the 775 results were still not in Thai.
2. **Explore relies on that filter.** It asks for `subject:"Fiction"` in Thai and gets 20 English books. Self-Help, Comics and History returned no Thai books either. Searching with Thai words works: `นิยาย` returned 20 Thai books, all with covers, and `พัฒนาตนเอง` returned 20 Thai books, 7 with covers.
3. **English titles rarely lead to the Thai edition.** Of 10 English titles, 7 returned no Thai edition in the first 20 results: *Atomic Habits*, *Harry Potter*, *Thinking, Fast and Slow*, *Acts of Desperation*, *Black Butler*, *The Old Man and the Sea* and *Kaiju No. 8*. *Murdle*, *Blue Lock* and *Gachiakuta* did. Sorting Thai first cannot help when none is returned.
4. **Print and e-book are separate records.** The print record often has no cover while the e-book has one and usually no ISBN. Author names can differ between the two (`ลิตเติ้ลสกายออฟมี` and `Littleskyofme`), so an exact author match would miss some.
5. **Thai text comes in two spellings that look the same.** `ำ` is sometimes stored as two characters (`ํ` + `า`), in 18 of the 84 different Thai titles in our results that contain it. The app's duplicate check treats the two as different titles, so it can miss a book the user already owns.

## The other sources

**Open Library.** None of the 50 by ISBN, none by title, and no covers. A known English ISBN worked in the same run, so the lookups were sound. Its search lists about 60,800 Thai-language records, of which about 430 have a cover. Its cover service also limits ISBN lookups to [100 every 5 minutes per address](https://openlibrary.org/dev/docs/api/covers). Not worth adding.

**Affiliate and publisher feeds.** Coverage per ISBN is **not testable without an approved account** (YEY-50, the owner's task). From public pages:

| Programme | What we found | Cover rights |
| --- | --- | --- |
| Shopee | An affiliate programme. The API for Thailand is described only by third parties. | The [Singapore terms](https://help.shopee.sg/portal/4/article/77189) grant no rights to Shopee's intellectual property and forbid automated extraction. We did not find the Thai terms. |
| SE-ED | Listed on [Cuelinks](https://www.cuelinks.com/campaigns/se-ed-books-affiliate-program) with links and banners, for visitors in Germany. No feed mentioned. | Not stated |
| Naiin | Its affiliate page refused our request (403), so we could not read it. | Not known |
| Lazada | Has an affiliate programme. Feed terms not found. | Not found |
| Accesstrade, Involve Asia | Affiliate networks. No public details of a book feed found. | Not found |

These programmes are for selling through links. Treat them as a way to earn, not as book data. Asking publishers directly is more promising: Google already has large covers for Matichon and Vibulkij.

**Books added by users (after M5).** This is the only source that can grow to cover what Thai readers really own, manga included. It needs answers first:

- **Rights:** photographing a cover does not give the user, or us, rights to the artwork. Get legal advice before showing one user's photo to others.
- **Start with facts:** share the title, author, ISBN, page count and size first. Keep photos private to the person who took them until the rights are clear.
- **Moderation:** wrong or offensive entries need a report button, a way to remove them, and a rule such as "shared once two people add the same ISBN".
- **Privacy:** strip location data from photos, and never show who added a book.

**National Library of Thailand.** It runs the [ISBN registry](https://e-service.nlt.go.th/), but we found no public API. Worth an email if we want official titles.

## Recommended search order

The rule already decided stays: **show the Thai edition first** when the app is in Thai or the region is Thailand.

1. **ISBN in Google Books.** Keep the scanned ISBN whatever happens next.
2. **No cover? Search the title.** Accept a result only if it is in Thai, has the same title, and has the same volume number when there is one. Take only its cover, and show it on the confirm sheet so the user can reject it.
3. **Title search.** Put results whose language is Thai first, in the app, because Google does not do it.
4. **Still no cover?** Offer to photograph it on the confirm sheet. Today only the manual form offers this.
5. **After M5:** look in our shared catalogue before Google.

## Proposed follow-up cards

None are created yet. Pick the ones you want.

| Card | Why | Size |
| --- | --- | --- |
| Treat both spellings of `ำ` as the same in the duplicate check | A bug today | Small |
| Explore: ask Google in Thai words instead of the language filter | Explore's subject searches return no Thai books | Small |
| Borrow a missing cover from another Thai edition | 4 → 12 covers on this list | Medium |
| Confirm sheet: photograph the cover when there is none, and Thai results first in search | Covers what Google lacks | Small |
| Shared catalogue of user-added books (M5) | The lasting fix | Large |
| Ask publishers for data and cover permission (owner, with YEY-50) | Large covers with clear rights | Owner |

## Method and limits

- **The list was fixed before any lookup**, and no book was swapped afterwards. ISBNs came from publishers' own pages, except two from the Thai book fair archive, two from publisher sample PDFs, and three from Kledthai, a distributor's shop. About a dozen pages or fewer were opened per site, within `robots.txt`, and nothing from them is used in the app.
- **Four rows are weaker (6 to 9).** Their ISBNs came from search results that quoted the linked page or PDF. We did not open those pages, so "in print" is not confirmed for them.
- **It is not a random sample.** Jamsai has 8 books, WeLearn 7, Matichon 6, Nanmee 6, Siam Inter 5, Saengdao 5, Phoenix Next 4, and five publishers have 1 or 2. Publishers whose sites show ISBNs are over-represented, and Amarin, one of the biggest, has only two books here (both from its imprint Praew). Read the numbers as "about half" and "almost none", not as exact shares.
- **Few are proven bestsellers.** We found no national bestseller list with ISBNs. Five books come from a publisher's bestseller page (Matichon 4, Jamsai 1), two from Vibulkij's "hot" page, five from a Siam Inter page that mixes new and bestselling titles, and one from a news story. The rest are current titles from publishers' shops.
- **"Any Thai edition" and "cover by title" were judged by hand** from the first 20 title results. A match needs the same title and the same volume. *Black Butler* has a Thai record with no volume number and no cover, so it counts as not found.
- Lookups ran from one location on one day.

To run it again, for each ISBN and title below (add `&key=`):

```
https://www.googleapis.com/books/v1/volumes?q=isbn:{isbn}&maxResults=20
https://www.googleapis.com/books/v1/volumes?q=isbn:{isbn}&maxResults=20&country=TH&langRestrict=th
https://www.googleapis.com/books/v1/volumes/{id}?country=TH          (page count, size, cover links)
https://www.googleapis.com/books/v1/volumes?q={title}&maxResults=20
https://openlibrary.org/api/books?bibkeys=ISBN:{isbn}&format=json&jscmd=data
https://openlibrary.org/search.json?q={title}
https://covers.openlibrary.org/b/isbn/{isbn}-L.jpg?default=false
```

The English titles were searched the same way, with the ten names in finding 3. The Explore check used `subject:"Fiction"`, `subject:"Self-Help"`, `subject:"Comics & Graphic Novels"` and `subject:"History"` with `langRestrict=th`, then the plain words `นิยาย` and `พัฒนาตนเอง`.

Compare titles after Unicode NFKC normalisation, and count a page count of 0 as missing.

## All 50 books

"By title" means the cover came from another Thai edition. Cover sizes are the largest version Google serves, in pixels. Pages are Google's figure, then the publisher's. The link on each ISBN is its source (rows 6 to 9: not opened, see above). Affiliate feeds are not testable for any row.

| # | Kind | ISBN | Title | Publisher | Listed as | In Google | Title correct | Cover | Pages | Height | Open Library |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Thai fiction | [9786160629633](https://www.jamsai.com/product-details/9786160629633/-/) | ต้นส้มอยู่บ้านเขา แต่ผลส้มหล่นมาบ้านเราตลอดเลย | Jamsai | in print | yes | yes | per volume only, 1744 × 2528 (volume 2) | – / 504 | – | no |
| 2 | Thai fiction | [9786160630813](https://www.jamsai.com/product-details/9786160630813/jiraphatjapendekdee-1/) | จิรภัทรจะเป็นเด็กดี | Jamsai | in print | yes | yes | per volume only, 1744 × 2616 (volume 1) | – / 640 | – | no |
| 3 | Thai fiction | [9786160636228](https://www.jamsai.com/product-details/9786160636228/star-scope/) | Star Scope เขตเคียงดาว | Jamsai | in print | other edition | – | by title, 1744 × 2574 | – / 400 | – | no |
| 4 | Thai fiction | [9786160635986](https://www.jamsai.com/product-details/9786160635986/thoraman-ram-luek/) | ทรมานรำลึก | Jamsai | in print | other edition | – | by title, 1744 × 2520 | – / 292 | – | no |
| 5 | Thai fiction | [9786160460724](https://www.nanmeebooks.com/product/four-regions/2307031222) | สี่แผ่นดิน | Nanmee | in print (2-volume set) | other edition | – | no | – / – | – | no |
| 6 | Thai fiction | [9786161836306](https://archive.thaibookfair.com/1751/siam-cemetery/) | สุสานสยาม | Praew | not confirmed | yes | yes | no | 419 / 420 | 21 cm | no |
| 7 | Thai fiction | [9786161820626](https://archive.thaibookfair.com/1808/kahon-maha-ratuek/) | กาหลมหรทึก | Praew | not confirmed | yes | yes | no | 212 / – | 21 cm | no |
| 8 | Thai fiction | [9786160047956](https://bundanjai-static.reeeed.com/book/clgvqoyo5ougp07890wka5dw2/preview/9786160047956PDF.pdf) | ครามรัก | Satapornbooks | not confirmed | other edition | – | by title, 1744 × 2541 | – / – | – | no |
| 9 | Thai fiction | [9786160047864](https://bundanjai-static.reeeed.com/book/clgusjpsz9aqm0789a37v27cr/preview/9786160047864PDF.pdf) | ทำ:นายทายว่า (ไม่) รัก | Satapornbooks | not confirmed | other edition | – | by title, 1744 × 2553 | – / – | – | no |
| 10 | Thai fiction | [9786167787572](https://kledthai.com/product/%E0%B8%9E%E0%B8%A3%E0%B9%89%E0%B8%AD%E0%B8%A1%E0%B8%AA%E0%B9%88%E0%B8%87-%E0%B8%81%E0%B8%B5%E0%B9%88%E0%B8%9A%E0%B8%B2%E0%B8%94-%E0%B9%82%E0%B8%94%E0%B8%A2-%E0%B8%9B%E0%B8%A3%E0%B8%B0%E0%B9%80/) | กี่บาด | Kombang | S.E.A. Write 2024 | yes | yes | no | 218 / – | 21 cm | no |
| 11 | Thai fiction | [9786167787664](https://kledthai.com/product/%E0%B8%99%E0%B8%B2%E0%B8%84%E0%B8%B2%E0%B8%A3%E0%B9%89%E0%B8%AD%E0%B8%87%E0%B9%84%E0%B8%AB%E0%B9%89-%E0%B8%9B%E0%B8%A3%E0%B8%B0%E0%B9%80%E0%B8%AA%E0%B8%A3%E0%B8%B4%E0%B8%90%E0%B8%A8%E0%B8%B1%E0%B8%81/) | นาคาร้องไห้ | Kombang | in print | yes | yes | no | – / – | – | no |
| 12 | Thai fiction | [9786168296592](https://kledthai.com/product/%E0%B8%94%E0%B8%B2%E0%B8%A3%E0%B8%B1%E0%B8%93%E0%B8%99%E0%B8%A4%E0%B8%A1%E0%B8%B4%E0%B8%95-%E0%B8%94%E0%B8%B2%E0%B8%99%E0%B8%B1%E0%B8%99%E0%B8%97%E0%B9%8C-%E0%B9%80%E0%B8%AB%E0%B8%A5%E0%B8%B7/) | ดารัณนฤมิต | 13357 | in print | yes | yes | no | 184 / 188 | 19 cm | no |
| 13 | Thai fiction | [9786166362633](https://www.matichonbook.com/p/5450/%E0%B8%AB%E0%B8%87%E0%B8%AA%E0%B9%8C%E0%B8%A5%E0%B8%B2%E0%B8%A2%E0%B8%A1%E0%B8%B1%E0%B8%87%E0%B8%81%E0%B8%A3-%E0%B8%9B%E0%B8%81%E0%B9%81%E0%B8%82%E0%B9%87%E0%B8%87.html) | หงส์ลายมังกร | Matichon | in print | no | – | no | – / 704 | – | no |
| 14 | Thai non-fiction | [9789740220121](https://www.matichonbook.com/p/5318/future-you-%E0%B9%80%E0%B8%A3%E0%B8%B2%E0%B8%88%E0%B8%B0%E0%B9%80%E0%B8%9B%E0%B9%87%E0%B8%99%E0%B9%83%E0%B8%84%E0%B8%A3-%E0%B9%83%E0%B8%99%E0%B9%82%E0%B8%A5%E0%B8%81%E0%B9%83%E0%B8%AB%E0%B8%A1%E0%B9%88.html) | Future You เราจะเป็นใคร...ในโลกใหม่ | Matichon | bestseller | yes | yes | yes, 1764 × 2554 | 272 / 272 | 21 cm | no |
| 15 | Thai non-fiction | [9789740220169](https://www.matichonbook.com/p/5413/%E0%B8%AA%E0%B8%B4%E0%B8%A3%E0%B8%B4%E0%B8%99%E0%B8%B4%E0%B8%A3%E0%B8%B1%E0%B8%99%E0%B8%94%E0%B8%A3%E0%B9%8C-%E0%B8%9E%E0%B8%A3%E0%B8%B0%E0%B8%9E%E0%B8%B1%E0%B8%99%E0%B8%9B%E0%B8%B5%E0%B8%AB%E0%B8%A5%E0%B8%A7%E0%B8%87.html) | สิรินิรันดร์ พระพันปีหลวง | Matichon | bestseller | no | – | no | – / 304 | – | no |
| 16 | Thai non-fiction | [9789740219460](https://www.matichonbook.com/p/5152/%E0%B8%A1%E0%B8%AD%E0%B8%87%E0%B9%80%E0%B8%82%E0%B8%A1%E0%B8%A3%E0%B9%81%E0%B8%A5%E0%B8%AA%E0%B8%A2%E0%B8%B2%E0%B8%A1.html) | มองเขมรแลสยาม | Matichon | bestseller | yes | yes | yes, 1760 × 2552 | 320 / 320 | 21 cm | no |
| 17 | Thai non-fiction | [9789740219217](https://www.matichonbook.com/p/5026/%E0%B8%81%E0%B8%B2%E0%B8%A3%E0%B9%80%E0%B8%A1%E0%B8%B7%E0%B8%AD%E0%B8%87%E0%B9%84%E0%B8%97%E0%B8%A2%E0%B8%AA%E0%B8%A1%E0%B8%B1%E0%B8%A2%E0%B8%9E%E0%B8%A3%E0%B8%B0%E0%B9%80%E0%B8%88%E0%B9%89%E0%B8%B2%E0%B8%81%E0%B8%A3%E0%B8%B8%E0%B8%87%E0%B8%98%E0%B8%99%E0%B8%9A%E0%B8%B8%E0%B8%A3%E0%B8%B5-%E0%B8%9E-16.html) | การเมืองไทยสมัยพระเจ้ากรุงธนบุรี | Matichon | bestseller | yes | yes | by title (2004 edition), 1724 × 2504 | 628 / 632 | 22 cm | no |
| 18 | Thai non-fiction | [9789740220473](https://www.matichonbook.com/p/5496/%E0%B8%84%E0%B8%A7%E0%B8%B2%E0%B8%A1%E0%B9%84%E0%B8%A1%E0%B9%88%E0%B8%A3%E0%B8%B9%E0%B9%89-%E0%B8%84%E0%B8%B7%E0%B8%AD-%E0%B8%84%E0%B8%A7%E0%B8%B2%E0%B8%A1%E0%B8%A3%E0%B8%B9%E0%B9%89%E0%B8%AD%E0%B8%A2%E0%B9%88%E0%B8%B2%E0%B8%87%E0%B8%AB%E0%B8%99%E0%B8%B6%E0%B9%88%E0%B8%87-%E0%B8%9F%E0%B8%B2%E0%B8%AA%E0%B8%95%E0%B9%8C%E0%B8%9F%E0%B8%B9%E0%B9%89%E0%B8%94%E0%B8%98%E0%B8%B8%E0%B8%A3%E0%B8%81%E0%B8%B4%E0%B8%88%E0%B8%A5%E0%B8%B3%E0%B8%94%E0%B8%B1%E0%B8%9A%E0%B8%97%E0%B8%B5%E0%B9%88-37.html) | ความไม่รู้ คือ ความรู้อย่างหนึ่ง | Matichon | bestseller (news story) | no | – | no | – / 216 | – | no |
| 19 | Thai non-fiction | [9786163889089](https://www.saengdao.com/product/mafia-plon-chat/) | มาเฟียปล้นชาติ | Saengdao | in print | other edition | – | no | – / 664 | – | no |
| 20 | Thai non-fiction | [9786163881151](https://www.saengdao.com/product/9786163881151/) | ไพ่ยิปซี (ทาโร่ต์) | Saengdao | in print | no | – | no | – / 176 | – | no |
| 21 | Thai non-fiction | [9786163889218](https://www.saengdao.com/product/state-political-violence-thailand/) | ความรุนแรงทางการเมืองโดยรัฐในสังคมไทย | Saengdao | in print | no | – | no | – / 544 | – | no |
| 22 | Thai non-fiction | [9786168390337](https://www.jamsai.com/product-details/9786168390337/kwa-cha-thueng-office/) | กว่าจะถึงออฟฟิศ | Jamsai | in print | no | – | no | – / 272 | – | no |
| 23 | Thai non-fiction | [9786162879098](https://www.welearnbook.com/product/51310-48551/%E0%B8%AA%E0%B8%B8%E0%B8%A0%E0%B8%B2%E0%B8%9E%E0%B8%8A%E0%B8%99%E0%B8%84%E0%B8%99%E0%B8%88%E0%B8%AD%E0%B8%87%E0%B9%80%E0%B8%A7%E0%B8%A3-%E0%B8%A8%E0%B8%B4%E0%B8%A5%E0%B8%9B%E0%B8%B0%E0%B8%81%E0%B8%B2%E0%B8%A3%E0%B8%94%E0%B9%88%E0%B8%B2%E0%B9%81%E0%B8%9A%E0%B8%9A%E0%B9%84%E0%B8%A3%E0%B9%89%E0%B8%84%E0%B8%B3%E0%B8%AB%E0%B8%A2%E0%B8%B2%E0%B8%9A) | สุภาพชนคนจองเวร | WeLearn | in print | no | – | no | – / 192 | – | no |
| 24 | Thai non-fiction | [9786162878961](https://www.welearnbook.com/product/51198-48237/the-red-book-of-manifest-%E0%B8%A7%E0%B8%B2%E0%B8%88%E0%B8%B2%E0%B8%9B%E0%B8%A3%E0%B8%B0%E0%B8%81%E0%B8%B2%E0%B8%A8%E0%B8%B4%E0%B8%95) | The Red Book of MANIFEST วาจาประกาศิต | WeLearn | in print | yes | half in Latin letters | no | 233 / 240 | 19 cm | no |
| 25 | Thai non-fiction | [9786162878329](https://www.welearnbook.com/product/50397-47191/the-black-book-of-manifest) | The Black Book of MANIFEST | WeLearn | in print | yes | yes | no | 181 / 192 | 19 cm | no |
| 26 | Translated | [9786162871429](https://www.welearnbook.com/product/19468-16024/%E0%B8%81%E0%B8%A5%E0%B9%89%E0%B8%B2%E0%B8%97%E0%B8%B5%E0%B9%88%E0%B8%88%E0%B8%B0%E0%B8%96%E0%B8%B9%E0%B8%81%E0%B9%80%E0%B8%81%E0%B8%A5%E0%B8%B5%E0%B8%A2%E0%B8%94-%E5%AB%8C%E3%82%8F%E3%82%8C%E3%82%8B%E5%8B%87%E6%B0%97) | กล้าที่จะถูกเกลียด | WeLearn | in print | yes | yes | no | – / 320 | – | no |
| 27 | Translated | [9786162874017](https://www.welearnbook.com/product/46891-42761/%E0%B8%84%E0%B8%B4%E0%B8%94-%E0%B9%80%E0%B8%A3%E0%B9%87%E0%B8%A7%E0%B9%81%E0%B8%A5%E0%B8%B0%E0%B8%8A%E0%B9%89%E0%B8%B2-%E0%B8%9B%E0%B8%81%E0%B8%AD%E0%B9%88%E0%B8%AD%E0%B8%99-thinking-fast-and-slow) | คิด, เร็วและช้า | WeLearn | in print | yes | yes | no | – / 808 | – | no |
| 28 | Translated | [9786162876080](https://www.welearnbook.com/product/46504-41973/%E0%B8%88%E0%B8%B4%E0%B8%95%E0%B8%A7%E0%B8%B4%E0%B8%97%E0%B8%A2%E0%B8%B2%E0%B8%AA%E0%B8%B2%E0%B8%A2%E0%B8%94%E0%B8%B2%E0%B8%A3%E0%B9%8C%E0%B8%81-%E6%80%9D%E3%81%84%E9%80%9A%E3%82%8A%E3%81%AB%E4%BA%BA%E3%82%92%E5%8B%95%E3%81%8B%E3%81%99%E3%83%A4%E3%83%90%E3%81%84%E8%A9%B1%E3%81%97%E6%96%B9) | จิตวิทยาสายดาร์ก | WeLearn | in print | yes | yes | no | 275 / 280 | 19 cm | no |
| 29 | Translated | [9786162878299](https://www.welearnbook.com/product/50179-46923/%E0%B9%80%E0%B8%81%E0%B8%A1%E0%B9%83%E0%B8%84%E0%B8%A3%E0%B8%86%E0%B9%88%E0%B8%B2-1-murdle-volume-1) | เกมใครฆ่า 1 | WeLearn | in print | yes | yes, no volume number | no | – / 400 | – | no |
| 30 | Translated | [9786160470747](https://www.nanmeebooks.com/product/harry-potter-philosopher-stone-2025/2501201758) | แฮร์รี่ พอตเตอร์ กับศิลาอาถรรพ์ | Nanmee | in print | yes | yes | no | – / – | 21 cm | no |
| 31 | Translated | [9786160471515](https://www.nanmeebooks.com/product/the-killer-shopping-list/2503101797) | ช็อปปิงลิสต์ของฆาตกร | Nanmee | in print | yes | yes | by title, 1500 × 2173 | – / – | – | no |
| 32 | Translated | [9786160473502](https://www.nanmeebooks.com/product/the-breakfast-shop-auntie-remembers-everything/2510142011) | ร้านอาหารเช้าและเรื่องเล่าของเหล่าวิญญาณ | Nanmee | in print | yes | yes | no | – / – | – | no |
| 33 | Translated | [9786160472765](https://www.nanmeebooks.com/product/village-of-weeping-demons/2506051853) | คำสาปหมู่บ้านปีศาจครวญ | Nanmee | in print | yes | yes | no | – / – | – | no |
| 34 | Translated | [9786160635108](https://www.jamsai.com/product-details/9786160635108/zhi-nv-1/) | กุนซือหญิงพลิกชะตาแคว้น เล่ม 1 | Jamsai | bestseller | yes | yes, no volume number | by title, 1744 × 2532 | – / 416 | – | no |
| 35 | Translated | [9786168390061](https://www.jamsai.com/product-details/9786168390061/azukariyasan/) | ร้านรับฝากสารพัด | Jamsai | in print | yes | yes | no | – / 208 | – | no |
| 36 | Translated | [9786160636006](https://www.jamsai.com/product-details/9786160636006/acts-of-desperation/) | Acts of Desperation รัก แหลก แตก สลาย | Jamsai | in print | other edition | – | by title, 1720 × 2484 | – / 312 | – | no |
| 37 | Translated | [9786163887245](https://www.saengdao.com/product/9786163887245/) | วิธีชนะมิตรและจูงใจคน | Saengdao | in print | other edition | – | no | – / 360 | – | no |
| 38 | Translated | [9786163887528](https://www.saengdao.com/product/9786163887528/) | ชายเฒ่ากลางทะเลลึก | Saengdao | in print | other edition | – | no | – / 216 | – | no |
| 39 | Manga and light novels | [9786166342901](https://www.siamintershop.com/product/%E0%B9%81%E0%B8%A2%E0%B8%81%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-kaijyu-no-8-go-relax-%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-01-02/11000408800050869) | KAIJYU No.8 GO RELAX เล่ม 1 | Siam Inter | new or bestselling | no | – | no | – / 168 | – | no |
| 40 | Manga and light novels | [9786164921573](https://www.siamintershop.com/product/%E0%B9%81%E0%B8%A2%E0%B8%81%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-%E0%B8%95%E0%B8%B1%E0%B9%89%E0%B8%87%E0%B9%81%E0%B8%95%E0%B9%88%E0%B8%A7%E0%B8%B1%E0%B8%99%E0%B8%99%E0%B8%B5%E0%B9%89%E0%B8%88%E0%B8%B0%E0%B9%80%E0%B8%9B%E0%B9%87%E0%B8%99-%E0%B8%8B%E0%B8%B4%E0%B8%95%E0%B8%B5%E0%B9%89%E0%B8%AE%E0%B8%B1%E0%B8%99%E0%B9%80%E0%B8%95%E0%B8%AD%E0%B8%A3%E0%B9%8C-%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-01-17/11000408800010931) | ตั้งแต่วันนี้จะเป็น ซิตี้ฮันเตอร์ เล่ม 1 | Siam Inter | new or bestselling | no | – | no | – / – | – | no |
| 41 | Manga and light novels | [9786165895620](https://www.siamintershop.com/product/%E0%B9%81%E0%B8%A2%E0%B8%81%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-%E0%B8%84%E0%B8%99%E0%B8%A5%E0%B8%B6%E0%B8%81%E0%B9%84%E0%B8%82%E0%B8%9B%E0%B8%A3%E0%B8%B4%E0%B8%A8%E0%B8%99%E0%B8%B2%E0%B8%A5%E0%B8%B1%E0%B8%9A-black-butler-%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-01-36-new/11000408800015755) | คนลึกไขปริศนาลับ BLACK BUTLER เล่ม 1 | Siam Inter | new or bestselling | no | – | no | – / – | – | no |
| 42 | Manga and light novels | [9786166059021](https://www.siamintershop.com/product/%E0%B9%81%E0%B8%A2%E0%B8%81%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-arte-%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-01-14/11000408800018000) | Arte เล่ม 1 | Siam Inter | new or bestselling | yes | yes, no volume number | no | – / 194 | – | no |
| 43 | Manga and light novels | [9786166342994](https://www.siamintershop.com/product/%E0%B9%81%E0%B8%A2%E0%B8%81%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-my-little-inferno-%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-01-02-%E0%B8%88%E0%B8%9A/11000408800051151) | MY LITTLE INFERNO เล่ม 1 | Siam Inter | new or bestselling | no | – | no | – / 208 | – | no |
| 44 | Manga and light novels | [9786166244724](https://www.phoenixnext.com/book-series/86.html) | 86 -เอทตี้ซิกซ์- เล่ม 14 | Phoenix Next | in print (light novel) | no | – | no | – / – | – | no |
| 45 | Manga and light novels | [9786164647336](https://www.phoenixnext.com/book-series/hell-mode.html) | HELL MODE อยากเล่นโหด ขอโหมดนรก เล่ม 1 | Phoenix Next | in print (light novel) | no | – | no | – / – | – | no |
| 46 | Manga and light novels | [9786164648692](https://www.phoenixnext.com/book-series/gachiakuta.html) | GACHIAKUTA เล่ม 1 | Phoenix Next | in print | yes | yes, no volume number | no | – / – | – | no |
| 47 | Manga and light novels | [9786166246803](https://www.phoenixnext.com/book-series/gachiakuta.html) | GACHIAKUTA เล่ม 18 | Phoenix Next | in print | no | – | no | – / – | – | no |
| 48 | Manga and light novels | [9786166079722](https://www.vibulkijshop.com/product/7167/%E0%B8%A2%E0%B8%AD%E0%B8%94%E0%B8%99%E0%B8%B1%E0%B8%81%E0%B8%AA%E0%B8%B7%E0%B8%9A%E0%B8%88%E0%B8%B4%E0%B9%8B%E0%B8%A7%E0%B9%82%E0%B8%84%E0%B8%99%E0%B8%B1%E0%B8%99-%E0%B9%80%E0%B8%A5%E0%B9%88%E0%B8%A1-108) | ยอดนักสืบจิ๋วโคนัน เล่ม 108 | Vibulkij | publisher's "hot" page | yes | yes | yes, 1440 × 2030 | 186 / – | – | no |
| 49 | Manga and light novels | [9786166079227](https://www.vibulkijshop.com/product/7107/blue-lock-%E0%B8%82%E0%B8%B1%E0%B8%87%E0%B8%94%E0%B8%A7%E0%B8%A5%E0%B9%81%E0%B8%82%E0%B9%89%E0%B8%87-36-%E0%B8%81%E0%B8%A3%E0%B8%B0%E0%B8%94%E0%B8%B2%E0%B8%A9%E0%B8%96%E0%B8%99%E0%B8%AD%E0%B8%A1%E0%B8%AA%E0%B8%B2%E0%B8%A2%E0%B8%95%E0%B8%B2) | BLUE LOCK ขังดวลแข้ง 36 | Vibulkij | publisher's "hot" page | yes | yes | yes, 1440 × 2031 | 194 / – | – | no |
| 50 | Manga and light novels | [9786160475872](https://www.nanmeebooks.com/product/detective-conan-history-comics-11/2611092269) | โคนัน ยอดนักสืบประวัติศาสตร์โลก 11 | Nanmee | new release | no | – | no | – / – | – | no |
