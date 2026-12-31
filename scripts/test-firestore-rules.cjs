const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  Timestamp,
  collection,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
  writeBatch,
} = require('firebase/firestore');

async function main() {
  const projectId = process.env.GCLOUD_PROJECT || 'demo-sd-lite-rules';
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  const env = await initializeTestEnvironment({
    projectId,
    firestore: { rules },
  });

  try {
    await env.clearFirestore();
    const alice = env.authenticatedContext('alice').firestore();
    const bob = env.authenticatedContext('bob').firestore();

    await assertSucceeds(setDoc(doc(alice, 'stories/story-alice'), {
      authorId: 'alice',
      authorName: 'Alice',
      body: 'قصة اختبار',
      createdAt: serverTimestamp(),
      expiresAt: Timestamp.fromDate(new Date(Date.now() + 24 * 60 * 60 * 1000)),
    }));

    await assertSucceeds(setDoc(doc(bob, 'stories/story-alice/replies/reply-1'), {
      authorId: 'bob',
      authorName: 'Bob',
      body: 'قصة جميلة',
      createdAt: serverTimestamp(),
    }));

    await assertSucceeds(setDoc(doc(alice, 'suggestions/suggestion-1'), {
      userId: 'alice',
      userName: 'Alice',
      category: 'اقتراح',
      title: 'تحسين البحث',
      body: 'أضيفوا فلاتر للبحث عن المجموعات.',
      status: 'new',
      createdAt: serverTimestamp(),
    }));
    await assertFails(getDoc(doc(bob, 'suggestions/suggestion-1')));

    const conversation = doc(alice, 'conversations/alice_bob');
    const voiceMessage = doc(alice, 'conversations/alice_bob/messages/voice-1');
    const voiceBatch = writeBatch(alice);
    voiceBatch.set(conversation, {
      memberIds: ['alice', 'bob'],
      memberNames: { alice: 'Alice', bob: 'Bob' },
      updatedAt: serverTimestamp(),
    });
    voiceBatch.set(voiceMessage, {
      senderId: 'alice',
      senderName: 'Alice',
      type: 'voice',
      audioBase64: 'YQ==',
      durationSeconds: 2,
      body: '',
      createdAt: serverTimestamp(),
      readBy: ['alice'],
      deliveredTo: ['alice'],
    });
    await assertSucceeds(voiceBatch.commit());

    const textBatch = writeBatch(bob);
    textBatch.set(doc(bob, 'conversations/alice_bob/messages/text-1'), {
      senderId: 'bob',
      senderName: 'Bob',
      type: 'text',
      body: 'مرحباً',
      createdAt: serverTimestamp(),
      readBy: ['bob'],
      deliveredTo: ['bob'],
    });
    await assertSucceeds(textBatch.commit());

    const groupRef = doc(alice, 'conversations/group-1');
    await assertSucceeds(setDoc(groupRef, {
      memberIds: ['alice', 'bob'],
      memberNames: { alice: 'Alice', bob: 'Bob' },
      memberRoles: { alice: 'owner', bob: 'member' },
      isGroup: true,
      createdBy: 'alice',
      groupName: 'مجموعة اختبار',
      lastMessage: '',
      updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(alice, 'conversations/group-1'), {
      memberIds: ['alice', 'bob'],
      memberNames: { alice: 'Alice', bob: 'Bob' },
      memberRoles: { alice: 'owner', bob: 'admin' },
      isGroup: true,
      createdBy: 'alice',
      groupName: 'مجموعة اختبار',
      lastMessage: '',
      updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(bob, 'conversations/group-1'), {
      memberIds: ['alice', 'bob'],
      memberNames: { alice: 'Alice', bob: 'Bob' },
      memberRoles: { alice: 'owner', bob: 'admin' },
      isGroup: true,
      createdBy: 'alice',
      groupName: 'اسم جديد بواسطة المشرف',
      lastMessage: '',
      updatedAt: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(bob, 'conversations/group-1'), {
      memberIds: ['bob'],
      memberNames: { bob: 'Bob' },
      memberRoles: { bob: 'owner' },
      isGroup: true,
      createdBy: 'alice',
      groupName: 'محاولة استيلاء',
      lastMessage: '',
      updatedAt: serverTimestamp(),
    }));

    const postRef = doc(alice, 'posts/post-interactions');
    await assertSucceeds(setDoc(postRef, {
      authorId: 'alice',
      body: 'منشور لاختبار التعليقات',
      audience: 'public',
      createdAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(bob, 'posts/post-interactions/comments/comment-1'), {
      authorId: 'bob',
      authorName: 'Bob',
      body: 'تعليق تجريبي',
      createdAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(alice, 'posts/post-interactions/comments/comment-1/replies/reply-1'), {
      authorId: 'alice',
      authorName: 'Alice',
      body: 'رد على التعليق',
      createdAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(alice, 'posts/post-interactions/comments/comment-1/reactions/alice'), {
      userId: 'alice',
      type: 'support',
      emoji: '🫂',
      label: 'ادعمه',
      createdAt: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(bob, 'posts/post-interactions/comments/comment-1/reactions/alice'), {
      userId: 'bob',
      type: 'angry',
      createdAt: serverTimestamp(),
    }));

    await assertFails(setDoc(doc(alice, 'admins/alice'), { role: 'owner' }));

    await assertSucceeds(setDoc(doc(alice, 'posts/post-1'), {
      authorId: 'alice',
      body: 'منشور تجريبي',
      audience: 'public',
      createdAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(bob, 'posts/post-1/reactions/bob'), {
      userId: 'bob',
      type: 'zabet',
      createdAt: serverTimestamp(),
    }));

    console.log('Firestore rules tests passed: stories and replies, suggestions privacy, voice/text messages, reactions, and owner protection.');
  } finally {
    await env.cleanup();
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
