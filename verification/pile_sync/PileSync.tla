------------------------------ MODULE PileSync ------------------------------
EXTENDS Naturals, FiniteSets, Sequences, TLC

CONSTANTS Books, NoBook, DeskCapacity, MaxQueue, MaxInbox

VARIABLES
  status, pileOf, scatter,
  queue, resume,
  pileInbox, deskInbox, scatterInbox,
  vPile, vDesk, vScatter, rearranging, gathered, smashFrom,
  rejected

db == <<status, pileOf, scatter>>
streams == <<pileInbox, deskInbox, scatterInbox>>
cubit == <<vPile, vDesk, vScatter, rearranging, gathered, smashFrom>>
vars == <<db, queue, resume, streams, cubit, rejected>>

Piles == {"main", "wishlist"}
Live == {"wish", "dong", "reading", "finished", "dnf"}
Statuses == Live \cup {"none", "deleted"}
StackedStatuses == {"dong", "wish"}

StackedIn(p) == {b \in Books : pileOf[b] = p /\ status[b] \in StackedStatuses}
OnDesk == {b \in Books : status[b] = "reading"}

CanTransitionTo(from, to) ==
  \/ from = "wish" /\ to = "dong"
  \/ from = "dong" /\ to = "reading"
  \/ from = "reading" /\ to \in {"finished", "dnf", "dong"}
  \/ from = "dnf" /\ to \in {"dong", "reading"}

Tx(op, book, to, pile, ids, rows, then) ==
  [op |-> op, book |-> book, to |-> to, pile |-> pile,
   ids |-> ids, rows |-> rows, then |-> then]

ChangeStatusTx(b, to) == Tx("ChangeStatus", b, to, "main", {}, {}, "none")
AddBookTx(b, p) == Tx("AddBook", b, "none", p, {}, {}, "none")
ReadAgainTx(b) == Tx("ReadAgain", b, "dong", "main", {}, {}, "none")
MarkBoughtTx(b) == Tx("MarkBought", b, "dong", "main", {}, {}, "none")
DeleteWishTx(b) == Tx("DeleteWish", b, "none", "wishlist", {}, {}, "none")
UndoAddTx(b) == Tx("UndoAdd", b, "none", "main", {}, {}, "none")
ReorderTx(ids, then, rows) == Tx("Reorder", NoBook, "none", "main", ids, rows, then)
SaveScatterTx(rows) == Tx("SaveScatter", NoBook, "none", "main", {}, rows, "none")
ClearScatterTx == Tx("ClearScatter", NoBook, "none", "main", {}, {}, "none")
ResetOrderTx == Tx("ResetOrder", NoBook, "none", "main", {}, {}, "none")
FetchTx(op) == Tx(op, NoBook, "none", "main", {}, {}, "none")

Init ==
  /\ status = [b \in Books |-> "none"]
  /\ pileOf = [b \in Books |-> "main"]
  /\ scatter = {}
  /\ queue = <<>>
  /\ resume = {}
  /\ pileInbox = <<>>
  /\ deskInbox = <<>>
  /\ scatterInbox = <<>>
  /\ vPile = {}
  /\ vDesk = {}
  /\ vScatter = {}
  /\ rearranging = FALSE
  /\ gathered = {}
  /\ smashFrom = FALSE
  /\ rejected = {}

Issue(tx) == queue' = Append(queue, tx)

Queued(seq, op) == \E i \in 1..Len(seq) : seq[i].op = op

WithFetch(seq, wanted, op) ==
  IF wanted /\ ~Queued(seq, op) THEN Append(seq, FetchTx(op)) ELSE seq

AfterCommit(booksChanged, scatterChanged) ==
  queue' = WithFetch(
             WithFetch(
               WithFetch(Tail(queue), booksChanged, "FetchPile"),
               booksChanged, "FetchDesk"),
             scatterChanged, "FetchScatter")

Head1 == Head(queue)

CanArrange == vPile # {} /\ ~rearranging /\ ~smashFrom

Shuffle ==
  /\ CanArrange
  /\ vScatter' = {}
  /\ Issue(ReorderTx(vPile, "ClearScatter", {}))
  /\ UNCHANGED <<db, resume, streams, vPile, vDesk, rearranging, gathered,
                 smashFrom, rejected>>

DefaultOrder ==
  /\ CanArrange
  /\ vScatter' = {}
  /\ Issue(ResetOrderTx)
  /\ UNCHANGED <<db, resume, streams, vPile, vDesk, rearranging, gathered,
                 smashFrom, rejected>>

StartRearranging ==
  /\ CanArrange
  /\ rearranging' = TRUE
  /\ UNCHANGED <<db, queue, resume, streams, vPile, vDesk, vScatter, gathered,
                 smashFrom, rejected>>

Gather(b) ==
  /\ rearranging
  /\ b \in (vScatter \cap vPile) \ gathered
  /\ gathered' = gathered \cup {b}
  /\ UNCHANGED <<db, queue, resume, streams, vPile, vDesk, vScatter,
                 rearranging, smashFrom, rejected>>

DoneRearranging(moved) ==
  /\ rearranging
  /\ rearranging' = FALSE
  /\ gathered' = {}
  /\ vScatter' = vScatter \ gathered
  /\ IF moved \/ gathered # {}
       THEN Issue(ReorderTx(vPile,
                            IF gathered # {} THEN "SaveScatter" ELSE "none",
                            vScatter \ gathered))
       ELSE UNCHANGED queue
  /\ UNCHANGED <<db, resume, streams, vPile, vDesk, smashFrom,
                 rejected>>

Smash ==
  /\ CanArrange
  /\ vScatter \cap vPile = {}
  /\ smashFrom' = TRUE
  /\ UNCHANGED <<db, queue, resume, streams, vPile, vDesk, vScatter,
                 rearranging, gathered, rejected>>

FullyScattered == smashFrom \/ (vPile # {} /\ vPile \subseteq vScatter)

Scattered ==
  /\ FullyScattered
  /\ Issue(SaveScatterTx(vPile))
  /\ UNCHANGED <<db, resume, streams, vPile, vDesk, vScatter, rearranging,
                 gathered, smashFrom, rejected>>

StartReading(b) ==
  /\ b \in vPile
  /\ ~rearranging
  /\ Cardinality(vDesk) < DeskCapacity
  /\ Issue(ChangeStatusTx(b, "reading"))
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

PutBack(b) ==
  /\ b \in vDesk
  /\ Issue(ChangeStatusTx(b, "dong"))
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

DetailChangeStatus(b, to) ==
  /\ status[b] \in Live
  /\ Issue(ChangeStatusTx(b, to))
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

AddBook(b, p) ==
  /\ status[b] = "none"
  /\ ~\E i \in 1..Len(queue) : queue[i].op = "AddBook" /\ queue[i].book = b
  /\ Issue(AddBookTx(b, p))
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

MarkBought(b) ==
  /\ status[b] = "wish"
  /\ Issue(MarkBoughtTx(b))
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

ReadAgain(b) ==
  /\ status[b] = "finished"
  /\ Issue(ReadAgainTx(b))
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

DeleteWish(b) ==
  /\ status[b] = "wish"
  /\ Issue(DeleteWishTx(b))
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

UndoAdd(b) ==
  /\ status[b] \in StackedStatuses
  /\ Issue(UndoAddTx(b))
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

Resume(tx) ==
  /\ resume' = resume \ {tx}
  /\ Issue(tx)
  /\ UNCHANGED <<db, streams, cubit, rejected>>

Refused ==
  /\ queue' = Tail(queue)
  /\ UNCHANGED <<db, resume, streams, cubit, rejected>>

BoughtIntoMain(b) ==
  /\ status' = [status EXCEPT ![b] = "dong"]
  /\ pileOf' = [pileOf EXCEPT ![b] = "main"]
  /\ scatter' = scatter \ {b}
  /\ AfterCommit(TRUE, b \in scatter)
  /\ UNCHANGED <<resume, streams, cubit, rejected>>

CommitChangeStatus ==
  LET b == Head1.book
      to == Head1.to
      from == status[b]
  IN
  /\ Head1.op = "ChangeStatus"
  /\ IF from \notin Live \/ ~CanTransitionTo(from, to)
       THEN Refused
     ELSE IF from = "wish"
       THEN BoughtIntoMain(b)
     ELSE IF to = "reading" /\ Cardinality(OnDesk) >= DeskCapacity
       THEN Refused
     ELSE /\ status' = [status EXCEPT ![b] = to]
          /\ scatter' = IF to = "reading" THEN scatter \ {b} ELSE scatter
          /\ AfterCommit(TRUE, to = "reading" /\ b \in scatter)
          /\ UNCHANGED <<pileOf, resume, streams, cubit, rejected>>

CommitMarkBought ==
  /\ Head1.op = "MarkBought"
  /\ IF status[Head1.book] = "wish"
       THEN BoughtIntoMain(Head1.book)
       ELSE Refused

CommitReadAgain ==
  /\ Head1.op = "ReadAgain"
  /\ IF status[Head1.book] = "finished"
       THEN /\ status' = [status EXCEPT ![Head1.book] = "dong"]
            /\ pileOf' = [pileOf EXCEPT ![Head1.book] = "main"]
            /\ AfterCommit(TRUE, FALSE)
            /\ UNCHANGED <<scatter, resume, streams, cubit, rejected>>
       ELSE Refused

CommitAddBook ==
  /\ Head1.op = "AddBook"
  /\ status' = [status EXCEPT ![Head1.book] =
                  IF Head1.pile = "wishlist" THEN "wish" ELSE "dong"]
  /\ pileOf' = [pileOf EXCEPT ![Head1.book] = Head1.pile]
  /\ AfterCommit(TRUE, FALSE)
  /\ UNCHANGED <<scatter, resume, streams, cubit, rejected>>

CommitDeleteWish ==
  /\ Head1.op = "DeleteWish"
  /\ IF status[Head1.book] = "wish"
       THEN /\ status' = [status EXCEPT ![Head1.book] = "deleted"]
            /\ AfterCommit(TRUE, FALSE)
            /\ UNCHANGED <<pileOf, scatter, resume, streams, cubit, rejected>>
       ELSE Refused

CommitUndoAdd ==
  /\ Head1.op = "UndoAdd"
  /\ IF status[Head1.book] \in StackedStatuses
       THEN /\ status' = [status EXCEPT ![Head1.book] = "deleted"]
            /\ scatter' = scatter \ {Head1.book}
            /\ AfterCommit(TRUE, Head1.book \in scatter)
            /\ UNCHANGED <<pileOf, resume, streams, cubit, rejected>>
       ELSE Refused

CommitReorder ==
  /\ Head1.op = "Reorder"
  /\ IF Head1.ids = StackedIn("main")
       THEN /\ AfterCommit(TRUE, FALSE)
            /\ resume' = CASE Head1.then = "ClearScatter" -> resume \cup {ClearScatterTx}
                           [] Head1.then = "SaveScatter" -> resume \cup {SaveScatterTx(Head1.rows)}
                           [] OTHER -> resume
            /\ UNCHANGED <<db, streams, cubit, rejected>>
       ELSE /\ queue' = Tail(queue)
            /\ rejected' = rejected \cup {"Reorder"}
            /\ UNCHANGED <<db, resume, streams, cubit>>

CommitSaveScatter ==
  /\ Head1.op = "SaveScatter"
  /\ IF Head1.rows \subseteq StackedIn("main")
       THEN /\ scatter' = Head1.rows
            /\ AfterCommit(FALSE, scatter # {} \/ Head1.rows # {})
            /\ UNCHANGED <<status, pileOf, resume, streams, cubit, rejected>>
       ELSE /\ queue' = Tail(queue)
            /\ rejected' = rejected \cup {"SaveScatter"}
            /\ UNCHANGED <<db, resume, streams, cubit>>

CommitClearScatter ==
  /\ Head1.op = "ClearScatter"
  /\ scatter' = {}
  /\ AfterCommit(FALSE, scatter # {})
  /\ UNCHANGED <<status, pileOf, resume, streams, cubit, rejected>>

CommitResetOrder ==
  /\ Head1.op = "ResetOrder"
  /\ scatter' = {}
  /\ AfterCommit(TRUE, scatter # {})
  /\ UNCHANGED <<status, pileOf, resume, streams, cubit, rejected>>

FetchPile ==
  /\ Head1.op = "FetchPile"
  /\ queue' = Tail(queue)
  /\ pileInbox' = Append(pileInbox, StackedIn("main"))
  /\ UNCHANGED <<db, resume, deskInbox, scatterInbox, cubit, rejected>>

FetchDesk ==
  /\ Head1.op = "FetchDesk"
  /\ queue' = Tail(queue)
  /\ deskInbox' = Append(deskInbox, OnDesk)
  /\ UNCHANGED <<db, resume, pileInbox, scatterInbox, cubit, rejected>>

FetchScatter ==
  /\ Head1.op = "FetchScatter"
  /\ queue' = Tail(queue)
  /\ scatterInbox' = Append(scatterInbox, scatter)
  /\ UNCHANGED <<db, resume, pileInbox, deskInbox, cubit, rejected>>

Commit ==
  /\ queue # <<>>
  /\ \/ CommitChangeStatus \/ CommitMarkBought \/ CommitReadAgain
     \/ CommitAddBook
     \/ CommitDeleteWish \/ CommitUndoAdd \/ CommitReorder \/ CommitSaveScatter
     \/ CommitClearScatter \/ CommitResetOrder
     \/ FetchPile \/ FetchDesk \/ FetchScatter

PileChanged ==
  /\ pileInbox # <<>>
  /\ vPile' = Head(pileInbox)
  /\ gathered' = gathered \cap Head(pileInbox)
  /\ pileInbox' = Tail(pileInbox)
  /\ UNCHANGED <<db, queue, resume, deskInbox, scatterInbox, vDesk, vScatter,
                 rearranging, smashFrom, rejected>>

DeskChanged ==
  /\ deskInbox # <<>>
  /\ vDesk' = Head(deskInbox)
  /\ deskInbox' = Tail(deskInbox)
  /\ UNCHANGED <<db, queue, resume, pileInbox, scatterInbox, vPile, vScatter,
                 rearranging, gathered, smashFrom, rejected>>

ScatterChanged ==
  /\ scatterInbox # <<>>
  /\ vScatter' = Head(scatterInbox)
  /\ smashFrom' = IF Head(scatterInbox) # {} THEN FALSE ELSE smashFrom
  /\ scatterInbox' = Tail(scatterInbox)
  /\ UNCHANGED <<db, queue, resume, pileInbox, deskInbox, vPile, vDesk,
                 rearranging, gathered, rejected>>

PileCubitActs ==
  \/ Shuffle \/ DefaultOrder \/ StartRearranging \/ Smash \/ Scattered
  \/ \E b \in Books : Gather(b) \/ StartReading(b) \/ PutBack(b)
  \/ \E moved \in BOOLEAN : DoneRearranging(moved)
  \/ \E tx \in resume : Resume(tx)

OtherScreensAct ==
  \/ \E b \in Books, to \in {"reading", "finished", "dnf", "dong"} : DetailChangeStatus(b, to)
  \/ \E b \in Books, p \in Piles : AddBook(b, p)
  \/ \E b \in Books : MarkBought(b) \/ ReadAgain(b) \/ DeleteWish(b)
                       \/ UndoAdd(b)

StreamsDeliver == PileChanged \/ DeskChanged \/ ScatterChanged

Next == PileCubitActs \/ OtherScreensAct \/ Commit \/ StreamsDeliver

Spec == Init /\ [][Next]_vars

Bounds ==
  /\ Len(queue) <= MaxQueue
  /\ Len(pileInbox) <= MaxInbox
  /\ Len(deskInbox) <= MaxInbox
  /\ Len(scatterInbox) <= MaxInbox

Symmetry == Permutations(Books)

TypeOK ==
  /\ status \in [Books -> Statuses]
  /\ pileOf \in [Books -> Piles]
  /\ scatter \subseteq Books
  /\ vPile \subseteq Books /\ vDesk \subseteq Books /\ vScatter \subseteq Books
  /\ gathered \subseteq vPile
  /\ rejected \subseteq {"Reorder", "SaveScatter"}

DeskLimit == Cardinality(OnDesk) <= DeskCapacity

KindMatchesPile ==
  \A b \in Books :
    /\ status[b] = "wish" => pileOf[b] = "wishlist"
    /\ status[b] \in {"dong", "reading", "finished", "dnf"} => pileOf[b] = "main"

ScatterOnlyStacked == scatter \subseteq StackedIn("main")

LegalStep(from, to) ==
  \/ from = to
  \/ CanTransitionTo(from, to)
  \/ from = "none" /\ to \in {"wish", "dong"}
  \/ from \in StackedStatuses /\ to = "deleted"
  \/ from = "finished" /\ to = "dong"

LegalTransitions == [][\A b \in Books : LegalStep(status[b], status'[b])]_vars

ReorderNeverRejected == "Reorder" \notin rejected

SaveScatterNeverRejected == "SaveScatter" \notin rejected
=============================================================================
