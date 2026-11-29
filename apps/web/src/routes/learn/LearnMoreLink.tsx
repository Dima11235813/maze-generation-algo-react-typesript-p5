/**
 * "Learn more" links (WI-06f): an algorithm's `docsSlug` opens the lesson that teaches it, or the
 * module that owns it on the Learn index while no lesson does (`resolveDocsSlug`).
 */
import type { AlgorithmMeta } from '@maze/core';
import { cn } from '@maze/ui';
import { Link } from '@tanstack/react-router';
import { GraduationCap } from 'lucide-react';
import { moduleAnchor, resolveDocsSlug, targetTitle } from '../../content/learn/learnLinks';

type LinkedAlgorithm = Pick<AlgorithmMeta, 'id' | 'name' | 'docsSlug'>;

const LINK =
  'inline-flex min-h-6 items-start gap-1.5 font-medium text-accent underline-offset-2 hover:underline';

export interface LearnMoreLinkProps {
  meta: LinkedAlgorithm;
  /** `labelled` shows "Learn more: <lesson>"; `bare` shows the lesson or module alone. */
  variant?: 'labelled' | 'bare';
  className?: string;
}

export function LearnMoreLink({ meta, variant = 'labelled', className }: LearnMoreLinkProps) {
  const target = resolveDocsSlug(meta.docsSlug);
  if (!target) return null;
  const planned = target.module.lessons.length === 0;
  const lead = variant === 'labelled' ? 'Learn more: ' : '';
  const title = targetTitle(target);
  // The name is spelled out rather than assembled from visually hidden spans, whose spacing differs
  // between engines ("Learn moreabout ..." in jsdom). It starts with the visible text (WCAG 2.5.3),
  // then says which algorithm the link is for.
  const name = `${lead}${title}${planned ? ' (planned)' : ''}, for ${meta.name}`;
  const content = (
    <>
      <GraduationCap className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
      <span>
        {lead}
        {title}
        {planned ? <span className="font-normal text-muted"> (planned)</span> : null}
      </span>
    </>
  );
  return target.kind === 'lesson' ? (
    <Link
      to="/learn/$lessonId"
      params={{ lessonId: target.lesson.id }}
      aria-label={name}
      className={cn(LINK, className)}
    >
      {content}
    </Link>
  ) : (
    <Link
      to="/learn"
      hash={moduleAnchor(target.module)}
      aria-label={name}
      className={cn(LINK, className)}
    >
      {content}
    </Link>
  );
}

export interface LearnMoreListProps {
  algorithms: readonly LinkedAlgorithm[];
}

/** One "Learn more" link per algorithm (Race racers), each under the algorithm's name. */
export function LearnMoreList({ algorithms }: LearnMoreListProps) {
  const linked = algorithms.filter(
    (a, i) =>
      resolveDocsSlug(a.docsSlug) !== null && algorithms.findIndex((b) => b.id === a.id) === i,
  );
  if (linked.length === 0) return <p className="text-sm text-muted">No lessons yet.</p>;
  return (
    <ul aria-label="Lessons for these algorithms" className="flex flex-col gap-2 text-sm">
      {linked.map((a) => (
        <li key={a.id} className="flex flex-col gap-0.5">
          <span className="text-xs text-muted">{a.name}</span>
          <LearnMoreLink meta={a} variant="bare" />
        </li>
      ))}
    </ul>
  );
}
