# Search
- Date: 2026-12-07
- Status: accepted

## Context
Apple ranks by popularity. Podcast Index knows more podcasts, and gives the
feed id and the description. So the search asks both (`MergedDirectory`).

Both directories match whole words only. While the user types, the last
word is often incomplete (`TypeaheadDirectory`).

## Feature

### Typing
- The search starts after a pause of 700 ms, with three letters at least
  ([the typing](../../development.md#the-search-while-the-user-types)).
- The pause is longer than in Meteok: each search asks two directories, up to
  two times each.
- Without a search, the page shows Trending.

### Merge of the two directories
- Results whose title has the typed text come first, then the others.
- In each group: the results of Apple in their order, then the podcasts
  that only Podcast Index found.
- The app asks each directory for 60 results (`searchSize`), and shows all
  that they give. It never cuts a list after the answer: Apple would push out
  the shows that only Podcast Index knows.
- Why 60: Podcast Index gives 60 at most, also when the app asks for 1000.
  Apple gives about 100 at most (measured on 2026-12-13). The app asks for one
  page only.
- A podcast found by both shows once: same Apple id, or same feed URL. It
  has the details of Podcast Index and the id of Apple.
- When one directory fails, the results of the other show alone, as
  `PartialResults`. Causes: a rate limit, no key, or the network.
- The search fails only when both fail. It then gives the error of Podcast
  Index.
- Trending comes from Podcast Index only. Without the key, or with a refused
  one, a card opens the page of the key, that tells how to get
  one. With the key, Trending loads.
- The search asks only the directories: it does not read the address of a feed
  ([decision 0003](../decision/0003-search-by-feed-address.md)).

### Half-typed last word
- For a search of many words, the search also runs without the last word.
- From that second list, it keeps the results with a word of the title or
  of the author that starts with the last word.
- It merges both lists. Results with the typed text come first.
- A podcast in both lists shows once: same Apple id, or same feed URL.
- A cache is under it: the shorter search repeats while the last word
  grows. The two searches ask for the same size, so they share the cache.

## Examples
- Good: the user types "tout est n". The search also asks "tout est", and
  "Tout est nul" shows.
- Good: Apple answers with an error 429. The results of Podcast Index
  show, and the next search asks Apple again.
- Bad: a show that only Podcast Index knows is not in the results, because
  Apple gave `max` results first.
