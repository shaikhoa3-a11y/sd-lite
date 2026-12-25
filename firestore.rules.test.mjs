import { after, before, beforeEach, test } from 'node:test';
import { strict as assert } from 'node:assert';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, Timestamp, serverTimestamp } from 'firebase/firestore';
import { readFile } from 'node:fs/promises';

const projectId = 'demo-zuno-rules';
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: await readFile('firestore.rules', 'utf8') },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/userA'), { uid: 'userA', isSuspended: false });
    await setDoc(doc(db, 'users/userB'), { uid: 'userB', isSuspended: false });
    // Real app-created user profiles may predate the isSuspended field.
    await setDoc(doc(db, 'users/userWithoutSuspensionFlag'), { uid: 'userWithoutSuspensionFlag', displayName: 'Legacy user' });
    await setDoc(doc(db, 'users/suspended'), { uid: 'suspended', isSuspended: true, suspensionReason: 'policy' });
    await setDoc(doc(db, 'admins/adminC'), { role: 'admin' });
    await setDoc(doc(db, 'admins/ownerD'), { role: 'super_admin' });
    await setDoc(doc(db, 'posts/privatePost'), { authorId: 'userA', body: 'private', audience: 'onlyMe' });
    await setDoc(doc(db, 'posts/publicPost'), { authorId: 'userA', body: 'public', audience: 'public' });
    await setDoc(doc(db, 'stories/activeStory'), {
      authorId: 'userA', body: 'active',
      createdAt: Timestamp.now(),
      expiresAt: Timestamp.fromMillis(Date.now() + 60 * 60 * 1000),
    });
    await setDoc(doc(db, 'stories/expiredStory'), {
      authorId: 'userA', body: 'expired',
      createdAt: Timestamp.fromMillis(Date.now() - 48 * 60 * 60 * 1000),
      expiresAt: Timestamp.fromMillis(Date.now() - 60 * 1000),
    });
    await setDoc(doc(db, 'supportTickets/ticketA'), {
      userId: 'userA', subject: 'Need help', details: 'Please help me with this issue', category: 'technical', status: 'open',
    });
    await setDoc(doc(db, 'conversations/groupA'), {
      memberIds: ['userA', 'userB', 'userC'],
      memberNames: { userA: 'A', userB: 'B', userC: 'C' },
      isGroup: true, groupName: 'Group A', createdBy: 'userA',
      memberRoles: { userA: 'owner', userB: 'moderator', userC: 'member' },
    });
    await setDoc(doc(db, 'conversations/directBlocked'), {
      memberIds: ['userA', 'userB'], isGroup: false,
    });
    await setDoc(doc(db, 'users/userC'), { uid: 'userC', isSuspended: false });
    await setDoc(doc(db, 'conversations/directOpen'), {
      memberIds: ['userA', 'userC'], isGroup: false,
    });
    await setDoc(doc(db, 'conversations/directOpen/messages/messageA'), {
      senderId: 'userA', senderName: 'A', body: 'hello',
      readBy: ['userA'], deliveredTo: ['userA'],
    });
    await setDoc(doc(db, 'friendRequests/acceptedBeforeBlock'), {
      fromUid: 'userA', toUid: 'userB', status: 'accepted',
    });
    await setDoc(doc(db, 'blocks/userA_userB'), {
      blockerId: 'userA', blockedId: 'userB',
    });
  });
});

test('post creation enforces owner, audience, and the exact client schema', async () => {
  const validPost = {
    authorId: 'userA', authorName: 'A', body: 'Hello ZUNO',
    audience: 'public', mentions: [], mentionNames: {}, likes: 0,
    createdAt: serverTimestamp(),
  };
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'posts/newPost'), validPost));
  await assertFails(setDoc(doc(dbFor('userB'), 'posts/forgedPost'), {
    ...validPost, authorId: 'userA',
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'posts/extraFieldPost'), {
    ...validPost, isAdmin: true,
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'posts/unsupportedAudiencePost'), {
    ...validPost, audience: 'friends',
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'posts/tooManyMentionsPost'), {
    ...validPost, mentions: Array.from({ length: 11 }, (_, i) => 'user' + i),
  }));
});

test('support ticket creation enforces the exact client schema and timestamps', async () => {
  const validTicket = {
    userId: 'userA', subject: 'Need help', details: 'Please help me with this issue',
    category: 'technical', status: 'open',
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  };
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'supportTickets/newTicket'), validTicket));
  await assertFails(setDoc(doc(dbFor('userB'), 'supportTickets/forgedTicket'), {
    ...validTicket, userId: 'userA',
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'supportTickets/extraTicket'), {
    ...validTicket, adminReply: 'forged',
  }));
});

after(async () => {
  await env.cleanup();
});

const dbFor = (uid) => env.authenticatedContext(uid).firestore();

test('accounts without an isSuspended field remain signed in for Firestore rules', async () => {
  const db = dbFor('userWithoutSuspensionFlag');
  await assertSucceeds(getDoc(doc(db, 'users/userWithoutSuspensionFlag')));
  await assertSucceeds(setDoc(doc(db, 'posts/postWithoutSuspensionFlag'), {
    authorId: 'userWithoutSuspensionFlag', authorName: 'Legacy user',
    body: 'Can publish', audience: 'public', mentions: [], mentionNames: {},
    likes: 0, createdAt: serverTimestamp(),
  }));
  await assertSucceeds(getDoc(doc(db, 'admins/userWithoutSuspensionFlag')));
});

test('users can read only their own private account document', async () => {
  await assertSucceeds(getDoc(doc(dbFor('userA'), 'users/userA')));
  await assertFails(getDoc(doc(dbFor('userA'), 'users/userB')));
});

test('admin can inspect user accounts but cannot suspend another admin', async () => {
  await assertSucceeds(getDoc(doc(dbFor('adminC'), 'users/userA')));
  await assertSucceeds(updateDoc(doc(dbFor('adminC'), 'users/userA'), {
    isSuspended: true, suspensionReason: 'abuse', suspendedBy: 'adminC', suspendedAt: Timestamp.now(),
  }));
  await assertFails(updateDoc(doc(dbFor('adminC'), 'users/adminC'), {
    isSuspended: true, suspensionReason: 'abuse', suspendedBy: 'adminC', suspendedAt: Timestamp.now(),
  }));
});

test('ordinary users cannot promote themselves or edit moderation fields', async () => {
  await assertFails(setDoc(doc(dbFor('userA'), 'admins/userA'), { role: 'super_admin' }));
  await assertFails(updateDoc(doc(dbFor('userA'), 'users/userA'), { isSuspended: true }));
});

test('only super admin can create ordinary admin membership', async () => {
  await assertFails(setDoc(doc(dbFor('adminC'), 'admins/newAdmin'), { role: 'admin' }));
  await assertSucceeds(setDoc(doc(dbFor('ownerD'), 'admins/newAdmin'), { uid: 'newAdmin', role: 'admin', createdAt: Timestamp.now(), createdBy: 'ownerD' }));
});

test('owner cannot demote or delete their own super-admin membership', async () => {
  await assertFails(updateDoc(doc(dbFor('ownerD'), 'admins/ownerD'), { role: 'admin' }));
  await assertFails((await import('firebase/firestore')).deleteDoc(doc(dbFor('ownerD'), 'admins/ownerD')));
});

test('private posts are visible to their author but not other users', async () => {
  await assertSucceeds(getDoc(doc(dbFor('userA'), 'posts/privatePost')));
  await assertFails(getDoc(doc(dbFor('userB'), 'posts/privatePost')));
  await assertSucceeds(getDoc(doc(dbFor('userB'), 'posts/publicPost')));
});

test('stories cannot be read after expiry', async () => {
  await assertSucceeds(getDoc(doc(dbFor('userB'), 'stories/activeStory')));
  await assertFails(getDoc(doc(dbFor('userB'), 'stories/expiredStory')));
});

test('users can read their own support tickets only', async () => {
  await assertSucceeds(getDoc(doc(dbFor('userA'), 'supportTickets/ticketA')));
  await assertFails(getDoc(doc(dbFor('userB'), 'supportTickets/ticketA')));
  await assertSucceeds(getDoc(doc(dbFor('adminC'), 'supportTickets/ticketA')));
});

test('suspended accounts cannot access application collections', async () => {
  await assertSucceeds(getDoc(doc(dbFor('suspended'), 'users/suspended')));
  await assertFails(getDoc(doc(dbFor('suspended'), 'posts/publicPost')));
});

test('blocked users cannot access an existing direct conversation', async () => {
  await assertFails(getDoc(doc(dbFor('userA'), 'conversations/directBlocked')));
  await assertFails(getDoc(doc(dbFor('userB'), 'conversations/directBlocked')));
});

test('group moderators cannot grant or revoke moderator roles', async () => {
  await assertFails(updateDoc(doc(dbFor('userB'), 'conversations/groupA'), {
    memberRoles: { userA: 'owner', userB: 'owner', userC: 'member' },
  }));
  await assertSucceeds(updateDoc(doc(dbFor('userA'), 'conversations/groupA'), {
    memberRoles: { userA: 'owner', userB: 'member', userC: 'moderator' },
  }));
});

test('conversation creation enforces direct-chat and group schemas', async () => {
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'conversations/directNew'), {
    memberIds: ['userA', 'userC'],
    memberNames: { userA: 'A', userC: 'C' },
    updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'conversations/directExtra'), {
    memberIds: ['userA', 'userC'],
    memberNames: { userA: 'A', userC: 'C' },
    updatedAt: serverTimestamp(),
    isAdmin: true,
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'conversations/directTooMany'), {
    memberIds: ['userA', 'userB', 'userC'],
    memberNames: { userA: 'A', userB: 'B', userC: 'C' },
    updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'conversations/groupNew'), {
    memberIds: ['userA', 'userC'],
    memberNames: { userA: 'A', userC: 'C' },
    isGroup: true,
    groupName: 'مجموعة اختبار',
    createdBy: 'userA',
    memberRoles: { userA: 'owner', userC: 'member' },
    lastMessage: '',
    updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'conversations/groupForgedOwner'), {
    memberIds: ['userA', 'userC'],
    memberNames: { userA: 'A', userC: 'C' },
    isGroup: true,
    groupName: 'مجموعة مزيفة',
    createdBy: 'userC',
    memberRoles: { userA: 'owner', userC: 'member' },
    updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'conversations/groupMissingRole'), {
    memberIds: ['userA', 'userC'],
    memberNames: { userA: 'A', userC: 'C' },
    isGroup: true,
    groupName: 'مجموعة ناقصة',
    createdBy: 'userA',
    memberRoles: { userA: 'owner' },
    updatedAt: serverTimestamp(),
  }));
});

test('friend requests and follows enforce ownership, schema, and document IDs', async () => {
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'friendRequests/userA_userC'), {
    fromUid: 'userA', fromName: 'A', toUid: 'userC', toName: 'C',
    status: 'pending', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'friendRequests/wrongId'), {
    fromUid: 'userA', fromName: 'A', toUid: 'userC', toName: 'C',
    status: 'pending', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'friendRequests/userA_userC_extra'), {
    fromUid: 'userA', fromName: 'A', toUid: 'userC', toName: 'C',
    status: 'pending', createdAt: serverTimestamp(), forged: true,
  }));
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'follows/userA_userC'), {
    followerId: 'userA', followingId: 'userC', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'follows/wrongId'), {
    followerId: 'userA', followingId: 'userC', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'follows/userA_userC'), {
    followerId: 'userB', followingId: 'userC', createdAt: serverTimestamp(),
  }));
});

test('a blocked pair cannot create a new friend request', async () => {
  await assertFails(setDoc(doc(dbFor('userA'), 'friendRequests/requestBlocked'), {
    fromUid: 'userA', toUid: 'userB', status: 'pending',
  }));
});


test('a pending friend request cannot be accepted after either party blocks the other', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'friendRequests/pendingBeforeBlock'), {
      fromUid: 'userA', toUid: 'userB', status: 'pending',
    });
  });
  await assertFails(updateDoc(doc(dbFor('userB'), 'friendRequests/pendingBeforeBlock'), {
    status: 'accepted',
  }));
});

test('accepted friend requests create only correctly keyed friendship records', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'friendRequests/userA_userC'), {
      fromUid: 'userA', toUid: 'userC', status: 'accepted',
    });
  });
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'friendships/userA_userC'), {
    members: ['userA', 'userC'], requestId: 'userA_userC', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'friendships/wrongId'), {
    members: ['userA', 'userC'], requestId: 'userA_userC', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'friendships/userA_userC_extra'), {
    members: ['userA', 'userC'], requestId: 'userA_userC', createdAt: serverTimestamp(), ownerId: 'userB',
  }));
});

test('a friendship cannot be created for a pair that has blocked each other', async () => {
  await assertFails(setDoc(doc(dbFor('userA'), 'friendships/blockedPair'), {
    members: ['userA', 'userB'],
    requestId: 'acceptedBeforeBlock',
    createdAt: Timestamp.now(),
  }));
});

test('public profile documents reject private contact fields', async () => {
  await assertFails(setDoc(doc(dbFor('userA'), 'publicProfiles/userA'), {
    uid: 'userA',
    displayName: 'User A',
    email: 'private@example.com',
    phone: '+201000000000',
  }));
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'publicProfiles/userA'), {
    uid: 'userA',
    displayName: 'User A',
    nickname: '',
    bio: '',
    hobbies: [],
    avatarUrl: '',
    coverUrl: '',
    profileVisibility: 'public',
    allowTagging: true,
    showOnlineStatus: true,
    isOnline: false,
    lastSeen: Timestamp.now(),
  }));
});


test('public profile visibility cannot be changed to an unenforced private mode', async () => {
  await assertFails(setDoc(doc(dbFor('userA'), 'publicProfiles/userA'), {
    uid: 'userA',
    displayName: 'User A',
    profileVisibility: 'friends',
  }));
});

test('comment and reply authorship and metadata cannot be forged or rewritten', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'posts/publicPost/comments/commentA'), {
      authorId: 'userA', authorName: 'A', body: 'original comment', createdAt: Timestamp.now(),
    });
  });
  await assertFails(setDoc(doc(dbFor('userB'), 'posts/publicPost/comments/spoofed'), {
    authorId: 'userA', authorName: 'A', body: 'forged', createdAt: Timestamp.now(),
  }));
  await assertFails(setDoc(doc(dbFor('userB'), 'posts/publicPost/comments/extraFields'), {
    authorId: 'userB', authorName: 'B', body: 'hello', createdAt: Timestamp.now(), moderationStatus: 'hidden',
  }));
  await assertFails(updateDoc(doc(dbFor('userA'), 'posts/publicPost/comments/commentA'), {
    authorId: 'userB',
  }));
  await assertSucceeds(setDoc(doc(dbFor('userB'), 'posts/publicPost/comments/commentA/replies/replyB'), {
    authorId: 'userB', authorName: 'B', body: 'valid reply', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userB'), 'posts/publicPost/comments/commentA/replies/spoofed'), {
    authorId: 'userA', authorName: 'A', body: 'forged reply', createdAt: Timestamp.now(),
  }));
  await assertFails(updateDoc(doc(dbFor('userB'), 'posts/publicPost/comments/commentA/replies/replyB'), {
    authorId: 'userA',
  }));
});

test('message recipients can append only their own read and delivery receipt', async () => {
  await assertSucceeds(updateDoc(doc(dbFor('userC'), 'conversations/directOpen/messages/messageA'), {
    readBy: ['userA', 'userC'],
    deliveredTo: ['userA', 'userC'],
  }));
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'conversations/directOpen/messages/messageB'), {
      senderId: 'userA', senderName: 'A', body: 'second message',
      readBy: ['userA'], deliveredTo: ['userA'],
    });
  });
  await assertFails(updateDoc(doc(dbFor('userC'), 'conversations/directOpen/messages/messageB'), {
    readBy: ['userA', 'userB', 'userC'],
    deliveredTo: ['userA', 'userB', 'userC'],
  }));
  await assertFails(updateDoc(doc(dbFor('userA'), 'conversations/directOpen/messages/messageA'), {
    readBy: ['userA', 'userB', 'userC'],
    deliveredTo: ['userA', 'userB', 'userC'],
  }));
});

test('block, report and notification writes reject forged or extra fields', async () => {
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'blocks/userA_userC'), {
    blockerId: 'userA', blockedId: 'userC', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'blocks/userA_userB'), {
    blockerId: 'userB', blockedId: 'userA', createdAt: Timestamp.now(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'blocks/userA_userB'), {
    blockerId: 'userA', blockedId: 'userB', createdAt: Timestamp.now(), isPermanent: false,
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'reports/reportSpoofed'), {
    reporterId: 'userB', targetType: 'user', targetId: 'userC',
    reason: 'This is a valid report reason', status: 'open', createdAt: Timestamp.now(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'notifications/notifSpoofed'), {
    actorId: 'userB', actorName: 'B', recipientId: 'userC',
    type: 'message', body: 'fake', read: false, createdAt: Timestamp.now(),
  }));
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'notifications/notifValid'), {
    actorId: 'userA', actorName: 'A', recipientId: 'userD',
    type: 'message', body: 'hello', read: false, createdAt: serverTimestamp(),
  }));
  await assertSucceeds(setDoc(doc(dbFor('userA'), 'notifications/postReaction'), {
    actorId: 'userA', actorName: 'A', recipientId: 'userD',
    type: 'post_reaction', body: 'أعجب بمنشورك.', read: false, createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'notifications/notifBlocked'), {
    actorId: 'userA', actorName: 'A', recipientId: 'userB',
    type: 'message', body: 'hello', read: false, createdAt: Timestamp.now(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'notifications/notifUnsupportedType'), {
    actorId: 'userA', actorName: 'A', recipientId: 'userC',
    type: 'arbitrary', body: 'hello', read: false, createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('userA'), 'notifications/notifEmptyBody'), {
    actorId: 'userA', actorName: 'A', recipientId: 'userC',
    type: 'message', body: '', read: false, createdAt: serverTimestamp(),
  }));
});

test('admin audit history is owner-readable, append-only, and actor-bound', async () => {
  const ownerDb = dbFor('ownerD');
  const eventRef = doc(ownerDb, 'adminAudit/ownerEvent');
  await assertSucceeds(setDoc(eventRef, {
    actorId: 'ownerD',
    targetId: 'userB',
    action: 'user_suspended',
    createdAt: serverTimestamp(),
  }));
  await assertSucceeds(getDoc(eventRef));
  await assertFails(getDoc(doc(dbFor('adminC'), 'adminAudit/ownerEvent')));
  await assertFails(getDoc(doc(dbFor('userA'), 'adminAudit/ownerEvent')));
  await assertFails(updateDoc(eventRef, { action: 'admin_removed' }));
  await assertFails((await import('firebase/firestore')).deleteDoc(eventRef));

  await assertFails(setDoc(doc(dbFor('userA'), 'adminAudit/forgedEvent'), {
    actorId: 'ownerD',
    targetId: 'userB',
    action: 'user_suspended',
    createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(dbFor('adminC'), 'adminAudit/wrongActor'), {
    actorId: 'ownerD',
    targetId: 'userB',
    action: 'user_suspended',
    createdAt: serverTimestamp(),
  }));
});
